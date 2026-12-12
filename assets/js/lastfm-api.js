// Shared Last.fm client. Load this before any page script that talks to
// Last.fm (home-lately.js on the homepage, listening.js on /listening) so
// the request plumbing lives in exactly one place.
//
// Requests go through the site's own Netlify function, which adds the API key
// and username server-side (netlify/functions/lastfm.js). To call a new
// Last.fm method or pass a new parameter, add it to that function's
// allowlist as well.
const LASTFM = (() => {
  const ROOT = "/.netlify/functions/lastfm";

  // GET a Last.fm API method as JSON; extra params join the query string.
  function api(method, params = {}) {
    const url = new URL(ROOT, window.location.origin);
    url.search = new URLSearchParams({ method, ...params }).toString();
    return fetch(url).then((r) => {
      if (!r.ok) throw new Error(`Last.fm ${method} → ${r.status}`);
      return r.json();
    });
  }

  return { api };
})();
