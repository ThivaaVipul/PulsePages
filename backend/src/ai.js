import { HttpError } from './http_error.js';
import { fetchSmallImage } from './images.js';
import { PICTURES } from './pictures.js';

const API_URL = 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions';

// One per attempt. The last one is a backup in case the first model is gone.
const CAPTION_MODELS = ['gemini-3.5-flash-lite', 'gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];
// The first one writes better. When it's too slow, the fast one takes over.
const JOURNAL_MODELS = ['gemini-3.6-flash', 'gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];
const ATTEMPT_TIME = 12_000;
const MAX_EVENTS = 50;

// They get their own list, without the pictures of the day so far.
const captionRules = (pictures) => `You turn moments of a private diary into comic panels. The user says what happened, maybe with a photo, and you answer with exactly four lines:

Photo: what the photo really shows, or none
Caption: the narrator's line under the panel
Sound: one sound word, like in a comic
Picture: the name of the drawing that fits best

Rules for the photo:
- Look at it before you write the caption. Name the main thing exactly, in at most 12 words, like "a black receipt printer with paper coming out".
- Say what it is, even when the user jokingly calls it something else. When you can't tell, say what it looks like.

Rules for the caption:
- At most 10 words, like the title of a comic episode.
- With a photo, always name the main thing in it. When the user jokes or asks what it is, play along and answer.
- The user's own words stand right above the caption, so never repeat them. Say it in a new, playful way.
- Every fact must come from the user or be clearly visible in the photo. Never add a task, problem, plan, reason, feeling, person, time or weather. If you add anything, the diary is wrong.
- Something the user is still doing isn't finished.
- No emoji, hashtags, quotation marks or exclamation marks.
- Write in the language of the user's text.

Examples:
- "Look at this monster", with a photo of a vacuum cleaner - good: "The monster is a vacuum cleaner". Bad: "Meeting a strange monster", because it doesn't say what is in the photo.
- "Building the shop app" - good: "The shop app, under construction". Bad: "I need to fix this button", because nobody spoke about a button.
- "Got to the office and opened my laptop" - good: "Office mode, switched on". Bad: "The office is quiet this morning", because nobody said it was quiet.

Rules for the sound:
- One word of 3 to 8 letters from A to Z, no punctuation. For example: tea is Slurp, a walk by the sea is Whoosh, a fixed bug is Splat, building is Bang.
- It has to fit what happened. For something sad or serious, use a quiet one like Sigh or Hush.
- Don't use a sound that the user already has today.

Choose the picture from: ${pictures.join(', ')}`;

const JOURNAL_RULES = `You write the diary page of the user's day, as the user, from the events they saved. It should sound like a person telling a friend about their day, not like a list.

Rules:
- Every fact must come from the events. Never add a task, problem, plan, reason, feeling, person, talk or weather. If you add anything, the diary is wrong. A short true page is better than a long one.
- Say things in your own words. Never put the user's words into a sentence where they don't fit.
- The first line is a title of at most 5 words, about the most interesting event.
- Then 1 to 3 short paragraphs, never more than 120 words in total. Put events that belong together in one sentence.
- Leave out events that don't tell anything, like "I don't know" or "test".
- "Photo shows" is what is really in the user's photo. When the user jokes about it, keep the joke and say what it is.
- Name a place only once, and only where it fits. Leave it out when it adds nothing.
- Follow the order of the events. Say "in the morning" or "around noon", not exact times. Don't start every sentence with "then", "next" or "finally".
- Write in the past tense. Something the user is still doing isn't finished: "Building the shop app" is "I worked on the shop app", not "I built the shop app".
- Short sentences and plain, everyday words.
- Don't start with "Today", and don't end with a lesson, a summary or thanks for the day.
- No emoji, lists, headings, links or Markdown.
- Write in the language the user writes in.

Example events: "Opened the shop" at 08:10 in Kandy. "Painting the shelves" at 09:30. "Hmm" at 09:40. "Look at this monster" at 11:00, photo shows a red vacuum cleaner.
Example page:
The monster in the shop

I opened the shop in Kandy in the morning and got to work on painting the shelves.

Before noon I met a monster. It was a red vacuum cleaner.

Reply with the title and the paragraphs only, with an empty line between them.`;

export async function writeCaption(body, userId, env) {
  const description = text(body.description);
  if (!description) throw new HttpError(400, 'A description is required');

  const placeName = text(body.placeName);
  const usedSounds = words(body.usedSounds);
  const event = [
    `What happened: ${description}`,
    placeName && `Place: ${placeName}`,
    usedSounds.length > 0 && `Sounds the user already has today: ${usedSounds.join(', ')}`,
  ].filter(Boolean).join('\n');
  const usedPictures = words(body.usedPictures);
  const pictures = PICTURES.filter((picture) => !usedPictures.includes(picture));

  const image = body.imageUrl && (await fetchSmallImage(body.imageUrl, userId, env));
  // Looking at a photo needs a bit more thinking.
  const effort = body.imageUrl ? 'low' : 'minimal';
  const ask = async (prompt) => {
    const content = image
      ? [
          { type: 'text', text: prompt },
          { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${image}` } },
        ]
      : prompt;
    const panel = toPanel(await askAi(CAPTION_MODELS, captionRules(pictures), content, 1000, env, effort));
    return { ...panel, photo: image ? panel.photo : null };
  };

  const panel = await ask(event);
  if (!repeats(panel.caption, description)) return panel;
  try {
    const second = await ask(`${event}\nThis caption only repeats the user, write another one: ${panel.caption}`);
    if (!repeats(second.caption, description)) return second;
  } catch {
    // The rest of the first answer is still good.
  }
  // No caption is better than the same text twice.
  return { ...panel, caption: '' };
}

/** Whether the caption has no words of its own. */
function repeats(caption, description) {
  const wordsOf = (value) => value.toLowerCase().split(/[^\p{L}\p{M}\p{N}]+/u).filter(Boolean);
  const known = new Set([...wordsOf(description), 'a', 'an', 'the', 'i', 'my']);
  return wordsOf(caption).every((word) => known.has(word));
}

export async function writeJournal(body, _userId, env) {
  if (!Array.isArray(body.events) || body.events.length === 0) {
    throw new HttpError(400, 'At least one event is required');
  }
  const events = body.events.slice(0, MAX_EVENTS).map((event, index) =>
    [
      `Event ${index + 1}: ${text(event?.description)}`,
      ['Time', event?.time],
      ['Place', event?.placeName],
      // Captions from the AI are left out, because a mistake in one would become
      // a fact in the journal. The app only sends what the user wrote themselves.
      ['Note', event?.note],
      ['Photo shows', event?.photo],
    ]
      .map((line) => (Array.isArray(line) ? text(line[1]) && `${line[0]}: ${text(line[1])}` : line))
      .filter(Boolean)
      .join('\n'),
  );
  const page = await askAi(JOURNAL_MODELS, JOURNAL_RULES, events.join('\n\n'), 4000, env);
  return { journal: JSON.stringify(toDelta(page)) };
}

/** Reads the four lines. What can't be used is null, except for the caption. */
function toPanel(reply) {
  const parts = { photo: '', caption: '', sound: '', picture: '' };
  let current = 'caption';
  for (const line of reply.split('\n')) {
    const [, name, value] = line.match(/^[\s*#-]*(photo|caption|sound|picture)[\s*]*:[\s*]*(.*)$/i) ?? [null, null, line];
    if (name) current = name.toLowerCase();
    parts[current] += ` ${value}`;
  }
  const sound = parts.sound.replace(/[\s!.*"]/g, '');
  const picture = parts.picture.replace(/[^a-z]/gi, '').toLowerCase();
  const photo = plain(parts.photo.replace(/\s+/g, ' ')).slice(0, 200);
  return {
    photo: /^(none\W*)?$/i.test(photo) ? null : photo,
    caption: plain(parts.caption.replace(/\s+/g, ' ')),
    sound: /^[a-z]{2,10}$/i.test(sound) ? sound : null,
    picture: PICTURES.includes(picture) ? picture : null,
  };
}

/** Turns the page into the format of the app's editor (a Quill delta). */
function toDelta(page) {
  const lines = page.split('\n').map(plain).filter(Boolean);
  const title = lines.length > 1 ? lines.shift() : null;
  return [
    ...(title ? [{ insert: title }, { insert: '\n', attributes: { header: 1 } }] : []),
    ...lines.map((line) => ({ insert: `${line}\n` })),
  ];
}

/** Removes Markdown and quotes around a line, in case the AI adds them anyway. */
function plain(line) {
  return line
    .trim()
    .replace(/^#+\s*/, '')
    .replace(/\*\*/g, '')
    .replace(/^["“](.*)["”]$/, '$1')
    .trim();
}

function words(value) {
  return Array.isArray(value) ? value.map(text).filter((word) => /^[a-z]{1,20}$/i.test(word)).slice(0, MAX_EVENTS) : [];
}

function text(value) {
  return typeof value === 'string' ? value.trim().slice(0, 2000) : '';
}

// maxTokens also has to cover the model's thinking, which isn't in the reply.
async function askAi(models, rules, content, maxTokens, env, effort = 'minimal') {
  for (const [index, model] of models.entries()) {
    try {
      const response = await fetch(API_URL, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.GEMINI_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model,
          // Someone is waiting, and these texts don't need much thinking.
          reasoning_effort: effort,
          messages: [
            { role: 'system', content: rules },
            { role: 'user', content },
          ],
          max_tokens: maxTokens,
        }),
        signal: AbortSignal.timeout(ATTEMPT_TIME),
      });
      if (response.ok) {
        const choice = (await response.json()).choices?.[0];
        const reply = choice?.message?.content;
        const isComplete = choice?.finish_reason !== 'length';
        if (isComplete && typeof reply === 'string' && reply.trim()) return reply.trim();
        console.warn('The AI reply was empty or cut off');
      } else {
        console.warn('Gemini failed:', model, response.status, await response.text());
      }
    } catch (error) {
      console.warn('Gemini did not answer in time:', model, error.name);
    }
    // The same model can be busy for a moment. Another one can start right away.
    if (models[index + 1] === model) await new Promise((done) => setTimeout(done, 1500));
  }
  throw new HttpError(502, 'The AI is not available right now');
}
