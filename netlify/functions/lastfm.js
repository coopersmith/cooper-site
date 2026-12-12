// Last.fm proxy. The browser asks /.netlify/functions/lastfm?method=…, and
// this function adds the API key (LASTFM_API_KEY, a Netlify environment
// variable) and the username server-side, so neither the key nor the ability
// to query other accounts is handed out in public JavaScript.
//
// Only the read methods the site actually calls are forwarded, with only the
// parameters those calls use. Anything else gets a 400, so the endpoint can't
// be used as a general-purpose Last.fm relay on this account's key.

const ROOT = 'https://ws.audioscrobbler.com/2.0/';
const USERNAME = process.env.LASTFM_USERNAME || 'coopersmith';

// method → CDN cache lifetime in seconds. Recent tracks drive the homepage's
// "now playing" line, so they stay fresh; charts move slowly; track/album info
// (used only for cover art) hardly ever changes.
const METHODS = {
  'user.getrecenttracks': 60,
  'user.gettopartists': 1800,
  'user.gettopalbums': 1800,
  'user.gettoptracks': 1800,
  'user.getweeklyartistchart': 3600,
  'user.getweeklyalbumchart': 3600,
  'user.getweeklytrackchart': 3600,
  'track.getinfo': 86400,
  'album.getinfo': 86400,
};

// Parameters passed through to Last.fm. `user`, `api_key` and `format` are
// always set here and never taken from the request.
const PARAMS = ['period', 'limit', 'page', 'from', 'to', 'artist', 'track', 'album', 'autocorrect'];
const MAX_PARAM_LENGTH = 300;

function reply(statusCode, body, extraHeaders = {}) {
  return {
    statusCode,
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      ...extraHeaders,
    },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  };
}

exports.handler = async function (event) {
  const apiKey = process.env.LASTFM_API_KEY;
  if (!apiKey) {
    console.error('LASTFM_API_KEY is not set');
    return reply(500, { error: 'Last.fm is not configured' });
  }

  const query = event.queryStringParameters || {};
  const method = String(query.method || '').toLowerCase();
  if (!Object.prototype.hasOwnProperty.call(METHODS, method)) {
    return reply(400, { error: 'Unsupported method' });
  }

  const params = new URLSearchParams({ method, user: USERNAME, api_key: apiKey, format: 'json' });
  for (const name of PARAMS) {
    const value = query[name];
    if (value == null || value === '') continue;
    if (String(value).length > MAX_PARAM_LENGTH) {
      return reply(400, { error: `Parameter too long: ${name}` });
    }
    params.set(name, value);
  }

  try {
    const res = await fetch(`${ROOT}?${params}`);
    const text = await res.text();
    if (!res.ok) {
      // Don't echo upstream bodies on failure: they can quote the request.
      console.error(`Last.fm ${method} → ${res.status}: ${text.slice(0, 200)}`);
      return reply(502, { error: `Last.fm returned ${res.status}` });
    }
    return reply(200, text, {
      // Cache at Netlify's CDN, keyed on the full query string, so repeat
      // page loads don't each spend a call against the key.
      'Cache-Control': `public, max-age=0, s-maxage=${METHODS[method]}`,
      'Netlify-Vary': 'query',
    });
  } catch (error) {
    console.error(`Last.fm ${method} request failed:`, error);
    return reply(502, { error: 'Failed to reach Last.fm' });
  }
};
