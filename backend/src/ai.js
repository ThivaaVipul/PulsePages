import { HttpError } from './http_error.js';
import { fetchSmallImage } from './images.js';

const API_URL = 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions';

// One per attempt. The last one is a backup in case the first model is gone.
const MODELS = ['gemini-3.5-flash-lite', 'gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];
const MAX_EVENTS = 50;

export async function writeCaption(body, userId, env) {
  const description = text(body.description);
  if (!description) throw new HttpError(400, 'A description is required');

  let content;
  if (body.imageUrl) {
    const image = await fetchSmallImage(body.imageUrl, userId, env);
    content = [
      {
        type: 'text',
        text: `Provide a detailed **single** description of this image as you are the one journaling the events on your day. My description: ${description}. Do not list multiple options. Describe the main subject in a concise, informative, and natural manner. Keep it under 50 words.`,
      },
      { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${image}` } },
    ];
  } else {
    const placeName = text(body.placeName);
    content = `Generate a single, well-structured caption based on the following event description${placeName ? ' and location' : ''}.
The caption should be engaging, vivid, and descriptive, yet concise.
Avoid multiple options or formatting styles, return only **one** refined caption.
Avoid adding random date and location details.

**Event Description:** "${description}"${placeName ? `\n**Event Location:** "${placeName}"` : ''}

Ensure the response is natural, human-like, and under 50 words as you are writing your daily journal.`;
  }
  return { caption: await askAi(content, 1000, env) };
}

export async function writeJournal(body, _userId, env) {
  if (!Array.isArray(body.events) || body.events.length === 0) {
    throw new HttpError(400, 'At least one event is required');
  }
  const summaries = body.events
    .slice(0, MAX_EVENTS)
    .map(
      (event) => `**Event Description:** ${text(event?.description)}
**Caption:** ${text(event?.caption) || 'No Caption'}
**PlaceName:** ${text(event?.placeName) || 'No PlaceName'}
**Address:** ${text(event?.placeAddress) || 'No Address'}`,
    )
    .join('\n\n');
  return { journal: await askAi(journalPrompt(summaries), 8000, env) };
}

function text(value) {
  return typeof value === 'string' ? value.trim().slice(0, 2000) : '';
}

// maxTokens also has to cover the model's thinking, which isn't in the reply.
async function askAi(content, maxTokens, env) {
  for (const [index, model] of MODELS.entries()) {
    const response = await fetch(API_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${env.GEMINI_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model,
        reasoning_effort: 'low',
        messages: [{ role: 'user', content }],
        temperature: 0.7,
        max_tokens: maxTokens,
      }),
    });
    if (response.ok) {
      const reply = (await response.json()).choices?.[0]?.message?.content;
      if (typeof reply === 'string' && reply.trim()) return reply.trim();
      console.warn('The AI reply was empty');
    } else {
      console.warn('Gemini failed:', model, response.status, await response.text());
    }
    // It can be busy for a moment.
    if (index < MODELS.length - 1) await new Promise((done) => setTimeout(done, 1500));
  }
  throw new HttpError(502, 'The AI is not available right now');
}

function journalPrompt(summaries) {
  return `Generate a well-structured journal entry summarizing the following events for the day. Use rich text formatting (e.g., bold, italic, underline, strikethrough, headings, colors, lists, links) and organize the content into paragraphs. Include details about the events, emotions, and locations. Make it engaging and reflective.

**IMPORTANT: Use actual Unicode emoji characters only.** Examples: 😊 🌳 🍕 🇫🇷 ❤️
Do NOT use any emoji-like sequences that look like "ð«ð·" or other encoded/escaped forms. When including flag emojis like the French flag, write the actual character 🇫🇷 not a code.

**Events:**
${summaries}

**Output Format:**
Return the journal content as a JSON array compatible with Flutter Quill's Delta format. Example:
[
  {"insert": "Journal Title\\n", "attributes": {"header": 1, "color": "#007bff"}},
  {"insert": "Today was a great day! 😊\\n"},
  {"insert": "I visited ", "attributes": {"bold": true}},
  {"insert": "Central Park 🌳", "attributes": {"italic": true, "color": "#28a745"}},
  {"insert": " and had a wonderful time.\\n"},
  {"insert": "Here are some highlights:\\n"},
  {"insert": "• Ate delicious food 🍕 \\n", "attributes": {"list": "bullet"}},
  {"insert": "• Took a long walk 🚶‍♂️ \\n", "attributes": {"list": "bullet"}},
  {"insert": "• Met an old friend 👋 \\n", "attributes": {"list": "bullet"}},
  {"insert": "\\n"},
  {"insert": "Check out more about Central Park ", "attributes": {"italic": true}},
  {"insert": "here", "attributes": {"link": "https://en.wikipedia.org/wiki/Central_Park"}},
  {"insert": ".\\n"}
]

**Important Rules that you must STRICTLY obey:**
- ABSOLUTELY NO MARKDOWN. Do NOT put asterisks (*), hashtags (#), or any styling symbols inside the "insert" text string.
- You must use ONLY the "attributes" JSON object to apply bold, italic, or headings. 
- Use ONLY actual Unicode emoji characters, not emoji codes or representations.
- Use proper spacing and punctuation without raw markdown symbols.
- Don't use random dates or locations.
- If the placename or address mentioned as "No PlaceName" or "No Address" then don't add it in the journal.
- Provide Reflections and Emotions about the events.
- Ensure the journal is well-structured and easy to read.
- Ensure at the end of the journal put a one line reflection about the day.
- Return ONLY the raw JSON array. Do not include conversational text.
- Ensure the last line ends with a newline character (\\n).`;
}
