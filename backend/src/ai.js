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
const captionRules = (pictures, canAsk) => `You turn moments of a private diary into comic panels. The user says what happened, maybe with a photo, and you answer with exactly ${canAsk ? 'six' : 'four'} lines:

Photo: what the photo really shows, or none
Caption: the narrator's line under the panel
Sound: one sound word, like in a comic
Picture: the name of the drawing that fits best${canAsk ? QUESTION_LINES : ''}

Rules for the photo:
- Look at it before you write the caption. Name the main things exactly, in at most 20 words, like "a black receipt printer with paper coming out" or "a toy astronaut with raised arms next to a toy snowman".
- Say what it is, even when the user jokingly calls it something else. When you can't tell, say what it looks like.

Rules for the caption:
- At most 10 words, like the title of a comic episode.
- With a photo, always name the main thing in it, but don't describe it like a label. Pick a small detail that the user didn't mention.
- What the user answered is a fact, and the best one you have. Use it. When something is theirs, say "my". When the user jokes or asks what it is, play along and answer.
- The user's own words stand right above the caption, so never repeat them. Say it in a new, playful way.
- Every fact must come from the user or be clearly visible in the photo. Never add a task, problem, plan, reason, feeling, person, time or weather. If you add anything, the diary is wrong.
- Something the user is still doing isn't finished.
- No emoji, hashtags, quotation marks or exclamation marks.
- Write in the language of the user's text.

Examples:
- "Look at this monster", with a photo of a vacuum cleaner - good: "The monster is a vacuum cleaner". Bad: "Meeting a strange monster", because it doesn't say what is in the photo.
- "Building the shop app" - good: "The shop app, under construction". Bad: "I need to fix this button", because nobody spoke about a button.
- "Toys under my desk", with a photo of a toy astronaut and a toy bear - good: "A tiny astronaut waves from under the desk". Bad: "Small toys under the desk", because it only says the same again.
- The same photo, and the user answered "They're mine" - good: "My astronaut and my bear guard the desk".
- "Got to the office and opened my laptop" - good: "Office mode, switched on". Bad: "The office is quiet this morning", because nobody said it was quiet.

Rules for the sound:
- One word of 3 to 8 letters from A to Z, no punctuation. For example: tea is Slurp, a walk by the sea is Whoosh, a fixed bug is Splat, building is Bang.
- It has to fit what happened. For something sad or serious, use a quiet one like Sigh or Hush.
- Don't use a sound that the user already has today.
${canAsk ? QUESTION_RULES : ''}
Choose the picture from: ${pictures.join(', ')}`;

const QUESTION_LINES = `
Question: one question for the user, or none
Answers: two or three answers to tap, with | between them, or none`;

const QUESTION_RULES = `
Rules for the question:
- You are a curious friend, not an interviewer. Ask for the one thing that only the user knows, and that would make the diary page better.
- Look for what is missing, in this order: whose it is, who was there, where it comes from, what it was for, how it went, what made it special. A photo of a thing mostly needs the first one, work mostly needs how it went.
- Never ask for something the user already said, for the time or place, or for what the photo shows. You can see that yourself.
- Don't guess in the question. "Whose toys are these?" is good. "Are these your toys from school?" is bad.
- Name the exact thing. "How was it?" and "How did you feel?" are bad, because they fit every moment.
- At most 8 easy words. Only one question, in the language of the user's text.
- Never ask about anything sad, private or serious, like illness, death, a fight, money or faith. Then write none.
- Write none when the words already tell the whole story, or when the answer wouldn't change the page. No question is better than a boring one.
- Don't ask the same kind of question that the user already got today.

Rules for the answers:
- What the user would most likely say, in at most 4 words each, the way they would say it.
- They must be really different from each other. Leave out "Other" and "I don't know", the user can also type or skip.

Examples:
- "Toys under my desk", with a photo of toys:
Question: Whose toys are these?
Answers: They're mine | A friend's | From the office
- "Building the shop app":
Question: How far did the shop app get?
Answers: It works now | Still stuck | Just started
- "Got a new plant", with a photo:
Question: Where is the plant from?
Answers: I bought it | It's a gift
- "Lunch with Amma at home": none, because it already says what, who and where.
- "Visited grandpa in the hospital": none, because it's a serious moment.
`;

const JOURNAL_RULES = `You write the diary page of the user's day, as the user, from the events they saved. It should sound like a person telling a friend about their day, not like a list.

Rules:
- Every fact must come from the events. Never add a task, problem, plan, reason, feeling, person, talk or weather. If you add anything, the diary is wrong. A short true page is better than a long one.
- Say things in your own words. Never put the user's words into a sentence where they don't fit.
- The first line is a title of at most 5 words, about the most interesting event.
- Then one short paragraph for each event, with 1 to 3 sentences. Its picture is next to it on the page, so write only about that event. Two events that really belong together can share a paragraph.
- Start every paragraph with the numbers of its events, like [2] or [3, 4]. Don't put any before the title.
- Never more than 8 paragraphs or 160 words in total. On a full day, one sentence for each event is enough, and small ones can be left out.
- Leave out events that don't tell anything, like "I don't know" or "test".
- "Answer" is what the user said when the app asked about the event. It's a fact, and often the most personal one, so use it. When something is theirs, say "my". Never mention that somebody asked.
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

[1] I opened the shop in Kandy in the morning.

[2] Then the shelves needed some color, so I got to work on painting them.

[4] Before noon I met a monster. It was a red vacuum cleaner.

Reply with the title and the numbered paragraphs only, with an empty line between them.`;

export async function writeCaption(body, userId, env) {
  const description = text(body.description);
  if (!description) throw new HttpError(400, 'A description is required');

  const placeName = text(body.placeName);
  const usedSounds = words(body.usedSounds);
  const answer = text(body.answer).slice(0, 200);
  // Older versions of the app can't show a question.
  const canAsk = body.canAsk === true && !answer;
  const asked = Array.isArray(body.asked) ? body.asked.map((question) => text(question).slice(0, 100)).filter(Boolean).slice(0, 10) : [];
  const event = [
    `What happened: ${description}`,
    placeName && `Place: ${placeName}`,
    ...answerLines(body.question, answer),
    canAsk && asked.length > 0 && `Questions the user already got today: ${asked.join(' ')}`,
    usedSounds.length > 0 && `Sounds the user already has today: ${usedSounds.join(', ')}`,
  ].filter(Boolean).join('\n');
  const usedPictures = words(body.usedPictures);
  const pictures = PICTURES.filter((picture) => !usedPictures.includes(picture));

  const image = body.imageUrl && (await fetchSmallImage(body.imageUrl, userId, env));
  // Looking at a photo and finding a good question need a bit more thinking.
  const effort = image || canAsk ? 'low' : 'minimal';
  const ask = async (prompt) => {
    const content = image
      ? [
          { type: 'text', text: prompt },
          { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${image}` } },
        ]
      : prompt;
    const panel = toPanel(await askAi(CAPTION_MODELS, captionRules(pictures, canAsk), content, 2000, env, effort));
    const { question, answers, ...rest } = panel;
    return {
      ...rest,
      photo: image ? panel.photo : null,
      ...(canAsk && (asked.includes(question) ? { question: null, answers: [] } : { question, answers })),
    };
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

/** What the user was asked about an event, and said. */
function answerLines(question, answer) {
  answer = text(answer).slice(0, 200);
  return answer ? [`Question: ${text(question).slice(0, 100)}`, `Answer: ${answer}`] : [];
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
      ...answerLines(event?.question, event?.answer),
    ]
      .map((line) => (Array.isArray(line) ? text(line[1]) && `${line[0]}: ${text(line[1])}` : line))
      .filter(Boolean)
      .join('\n'),
  );
  const page = await askAi(JOURNAL_MODELS, JOURNAL_RULES, events.join('\n\n'), 4000, env);
  const { title, paragraphs } = readPage(page, events.length);
  return {
    journal: JSON.stringify(toDelta(title, paragraphs)),
    // Which events each paragraph is about, so the app can put their pictures there.
    paragraphs: paragraphs.map((paragraph) => paragraph.events),
  };
}

/** Reads the lines of the answer. What can't be used is null, except for the caption. */
function toPanel(reply) {
  const parts = { photo: '', caption: '', sound: '', picture: '', question: '', answers: '' };
  let current = 'caption';
  for (const line of reply.split('\n')) {
    const [, name, value] = line.match(/^[\s*#-]*(photo|caption|sound|picture|question|answers)[\s*]*:[\s*]*(.*)$/i) ?? [null, null, line];
    if (name) current = name.toLowerCase();
    parts[current] += ` ${value}`;
  }
  const sound = parts.sound.replace(/[\s!.*"]/g, '');
  const picture = parts.picture.replace(/[^a-z]/gi, '').toLowerCase();
  const photo = plain(parts.photo.replace(/\s+/g, ' ')).slice(0, 200);
  const question = plain(parts.question.replace(/\s+/g, ' '));
  const isQuestion = /[?？؟]$/.test(question) && question.length <= 90;
  const answers = parts.answers.split('|').map((answer) => plain(answer).replace(/\.$/, ''))
    .filter((answer, index, all) => answer && answer.length <= 32 && all.indexOf(answer) === index);
  return {
    photo: /^(none\W*)?$/i.test(photo) ? null : photo,
    caption: plain(parts.caption.replace(/\s+/g, ' ')),
    sound: /^[a-z]{2,10}$/i.test(sound) ? sound : null,
    picture: PICTURES.includes(picture) ? picture : null,
    question: isQuestion ? question : null,
    // One answer alone isn't a choice.
    answers: isQuestion && answers.length > 1 ? answers.slice(0, 3) : [],
  };
}

/** Takes the numbers of the events off the paragraphs. */
function readPage(page, eventCount) {
  const lines = page.split('\n').map(plain).filter(Boolean).map((line) => {
    const [, numbers = '', words] = line.match(/^(?:\[([\d,\s]*)\])?\s*(.*)$/s);
    const events = numbers.split(',').map(Number).filter((number) => number >= 1 && number <= eventCount);
    return { text: plain(words), events: [...new Set(events)] };
  }).filter((line) => line.text);
  const title = lines.length > 1 ? lines.shift().text : null;
  return { title, paragraphs: lines };
}

/** Turns the page into the format of the app's editor (a Quill delta). */
function toDelta(title, paragraphs) {
  return [
    ...(title ? [{ insert: title }, { insert: '\n', attributes: { header: 1 } }] : []),
    ...paragraphs.map((paragraph) => ({ insert: `${paragraph.text}\n` })),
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
