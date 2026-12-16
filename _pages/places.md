---
layout: page
title: Places
description: "My recommended restaurants, bars, and haunts around the world, on a list and a map."
id: places
permalink: /places/
---

# Places

My recommended restaurants, bars, and haunts around the world. Pick where you're going, or browse the map.

{%- comment -%}Venues only — destination notes (type: Cities) are context
pages, not rows. place_* fields are distilled from the vault frontmatter by
_plugins/places.rb. The destination and type filters below are built from the
data, so they grow on their own as more places sync from Obsidian.{%- endcomment -%}
{% assign venues = site.notes | where: "place_kind", "venue" | sort: "title" %}
{% assign tree = site.data.places_tree %}

{%- comment -%}Trips (/travels/ writeups) are map data only — the list is
places, and a trip isn't one. Pinned trips only: a trip we couldn't place has
nothing to contribute to a map (_plugins/trips.rb logs it at build
time).{%- endcomment -%}
{% assign trips = site.notes | where: "trip_kind", "trip" | where_exp: "t", "t.trip_lat" | sort: "year" | reverse %}

{% assign types = "" | split: "" %}
{% for v in venues %}
  {% if v.place_type and v.place_type != '' %}{% unless types contains v.place_type %}{% assign types = types | push: v.place_type %}{% endunless %}{% endif %}
{% endfor %}
{% assign types = types | sort %}

{%- comment -%}Destination filter: a drill-down over the country → city →
neighborhood tree. A flat chip per city didn't scale — the
number of chips grew with the number of places (47 venues had produced 26 city
chips, 17 of them filtering to a single venue), and neighborhoods had no chip
at all. The country row, by contrast, is bounded by how much of the world
you've been to, and the levels below it only appear for branches you've opened.

Every tier is multi-select and they compose: Italy, or Florence + Milan, or
Florence + Tokyo. Selecting a child of a selected parent narrows (Italy →
Florence) rather than un-checking it, which is the gesture people actually
want from a drill-down; the parent then renders "mixed".

The row shows one level at a time — a breadcrumb drill-down. Tapping a
destination that has places inside it selects it *and* opens its level:
the row becomes that destination's chip (to re-pick the whole thing) followed
by its children, and a breadcrumb above it ("All destinations › United
States") steps back up. Levels never share a row, so there's never a question
of where one ends. Picks made on other levels stay visible below the row as
removable chips, which is what keeps Florence + Tokyo possible. (Two earlier
layouts: a row per tier stacked under the countries put children far from the
chip you tapped; children expanded inline after their parent couldn't show
where a run of neighborhoods ended without a box around each group.) Every
chip is baked into the DOM and shown/hidden by the script, so there's nothing
to construct at runtime.{%- endcomment -%}
<div class="media-toolbar places-toolbar">
  <div class="places-dest" role="group" aria-label="Filter by destination">
    <nav class="places-crumbs" aria-label="Destination level" hidden></nav>
    <div class="places-tier" data-tier="1">
      <button type="button" class="tag places-clear is-active" id="places-clear" aria-pressed="true">Everywhere</button>
      {%- for c in tree %}
      {% include place-chip.html n=c %}
      {%- for city in c.children %}
      {% include place-chip.html n=city %}
      {%- for a in city.children %}{% include place-chip.html n=a %}{% endfor %}
      {%- endfor %}
      {%- endfor %}
    </div>
    <div class="places-picked" hidden></div>
  </div>
  <div class="media-toolbar-controls">
    {%- comment -%}The four filters are one group so they wrap among
    themselves; the List/Map toggle sits outside it, pinned to the right edge
    (see _places.scss). It changes how the same set is shown rather than what
    is in it, and it was reading as a fifth filter stuck to the end of
    Sort.{%- endcomment -%}
    <div class="places-filter-group">
      <span class="sort-control">
        <label for="places-type">Type</label>
        <select id="places-type" class="sort-select">
          <option value="all">All</option>
          {% for t in types %}
          <option value="{{ t | slugify }}">{{ t }}</option>
          {% endfor %}
        </select>
      </span>
      {%- comment -%}Rating floor. This page is a list of recommendations, so it
      opens at the ones I'd actually send you to (5+ on the 7-point scale)
      rather than at everything I've ever filed. Every rung 1–7 is selectable,
      and "Any" additionally lets the unrated through: a venue with no rating
      can't be shown to clear a bar, so like the visit scope it drops out of any
      scoped view. It's the only filter here that doesn't start wide open, which
      is why the script carries a DEFAULT_RATING rather than treating "all" as
      the resting state the way the others do.{%- endcomment -%}
      <span class="sort-control">
        <label for="places-rating">Rating</label>
        {%- comment -%}The label is hidden under 600px (global .sort-control
        rule), where a bare "5+" is the least self-explanatory value in the row —
        the title says what the scale is, matching the "Out of 7" tooltip on the
        rating column elsewhere.{%- endcomment -%}
        <select id="places-rating" class="sort-select" title="Minimum rating, out of 7">
          <option value="all">Any</option>
          {%- for r in (1..7) %}
          <option value="{{ r }}"{% if r == 5 %} selected{% endif %}>{{ r }}{% unless r == 7 %}+{% endunless %}</option>
          {%- endfor %}
        </select>
      </span>
      {%- comment -%}Recency scope: some recommendations are a decade stale, so
      this narrows the list to places I've actually been lately. Values are a
      number of years back (or "all"); the cutoff is computed at runtime, not
      baked, so a scoped view never goes stale itself.{%- endcomment -%}
      <span class="sort-control">
        <label for="places-visited">Visited</label>
        <select id="places-visited" class="sort-select">
          <option value="all">Any time</option>
          <option value="1">Past year</option>
          <option value="2">Past 2 years</option>
          <option value="5">Past 5 years</option>
          <option value="10">Past 10 years</option>
        </select>
      </span>
      <span class="sort-control">
        <label for="places-sort">Sort</label>
        <select id="places-sort" class="sort-select" data-sort-scope="#places-library .places-list" data-sort-item="tbody tr">
          <option value="rating">Rating</option>
          <option value="visits">Most visited</option>
          <option value="date">Recent</option>
          <option value="az">A→Z</option>
        </select>
      </span>
    </div>
    <div class="media-toggle" role="group" aria-label="View mode">
      <button type="button" class="media-view-btn is-active" data-view="list">List</button>
      <button type="button" class="media-view-btn" data-view="map">Map</button>
    </div>
  </div>
</div>

<div id="places-library" class="view-list">

  <table class="index-table places-list">
    <thead>
      <tr>
        <th class="index-title">Name</th>
        <th class="index-meta">Type</th>
        <th class="index-meta">Where</th>
        <th class="index-date">Visits</th>
        <th class="index-date">Rating</th>
      </tr>
    </thead>
    <tbody>
    {% for v in venues %}
      {% assign disp = v.title | titlecase %}
      {% assign where = v.place_area | default: v.place_city | default: v.place_country %}
      {%- comment -%}The jump targets the most specific node the venue has, so
      a country-only venue still lands somewhere real.{%- endcomment -%}
      {% assign root_slug = v.place_path | first %}
      {% assign where_slug = v.place_area_slug | default: v.place_city_slug | default: root_slug %}
      <tr {% include place-row-attrs.html v=v %}>
        <td class="index-title"><a class="internal-link" href="{{ site.baseurl }}{{ v.url }}" title="{{ disp | escape }}">{{ disp }}</a></td>
        {%- comment -%}A venue synced before it was categorised has no type;
        an empty `.tag` renders as a stray pill, so leave the cell blank.
        Such venues also drop out of any Type selection, which is right —
        they aren't a kind of place yet.{%- endcomment -%}
        <td class="index-meta">{% if v.place_type and v.place_type != '' %}<span class="tag">{{ v.place_type }}</span>{% endif %}</td>
        {%- comment -%}The where name is a jump control: it filters to that
        destination and swings the map to it (see jumpToDest). Falls back to
        plain text with no JS.{%- endcomment -%}
        <td class="index-meta muted" title="{% if v.place_area %}{{ v.place_area | escape }}, {% endif %}{{ v.place_city | default: v.place_country | escape }}"><button type="button" class="place-jump" data-dest-jump="{{ where_slug }}" aria-label="Show {{ where | escape }} on the map">{{ where }}</button></td>
        <td class="index-date muted places-visits"{% if v.last_visit %} title="Last visit {{ v.last_visit | date: '%B %Y' }}"{% endif %}>{% if v.visit_count %}{{ v.visit_count }}{% endif %}</td>
        <td class="index-date muted media-rating">{%- if v.rating -%}<span class="rating-num" aria-label="{{ v.rating }} out of 7">{{ v.rating }}</span>{%- endif -%}</td>
      </tr>
    {% endfor %}
    </tbody>
  </table>

  {%- comment -%}Filters could always come up empty, but the recency scope
  makes it likely (a city you last saw in 2016, scoped to the past year), so
  say so rather than showing a bare empty table.{%- endcomment -%}
  <p class="places-empty muted" hidden></p>

  {%- comment -%}Trip rows: not shown, but carrying the same kind of data
  attributes the venue rows do, so the map runtime builds trip pins from the
  DOM exactly as it builds place pins — one source of truth per pin, no
  parallel JSON blob. Hidden from assistive tech too: every trip here is
  already a row on /travels/.{%- endcomment -%}
  {%- if trips.size > 0 -%}
  <table class="places-trips" hidden aria-hidden="true">
    <tbody>
    {%- for t in trips -%}
      <tr {% include trip-row-attrs.html t=t %}>
        <td class="index-title"><a class="internal-link" href="{{ site.baseurl }}{{ t.url }}">{{ t.title }}{% if t.subtitle %} {{ t.subtitle }}{% elsif t.year %} {{ t.year }}{% endif %}</a></td>
      </tr>
    {%- endfor -%}
    </tbody>
  </table>
  {%- endif -%}

  <div class="places-map-outer">
    <div id="places-map" aria-label="Map of recommended places"></div>
    <p class="places-map-note muted" hidden></p>
    {%- comment -%}Two pin shapes need one line of explanation; without trips
    to distinguish there's nothing to say.{%- endcomment -%}
    {%- if trips.size > 0 -%}
    <p class="places-map-legend muted">
      <span class="legend-item"><span class="legend-key legend-place" aria-hidden="true"></span> Places</span>
      <span class="legend-item"><span class="legend-key legend-trip" aria-hidden="true"></span> <a class="internal-link" href="{{ site.baseurl }}/travels/">Trips</a></span>
    </p>
    {%- endif -%}
  </div>

</div>

{%- comment -%}Export sits under the list/map: it's what you do *after*
filtering to the trip you're planning, not another filter control.{%- endcomment -%}
<div class="places-export-bar">
  <button type="button" class="tag places-export-btn" id="places-export-btn" aria-controls="places-export" aria-expanded="false">Export this view</button>
</div>

<div id="places-export" class="places-export" role="region" aria-label="Export this view" hidden>
  <div class="places-export-head">
    <strong id="places-export-title">Coop&rsquo;s Guide</strong>
    <span class="places-export-count" id="places-export-count"></span>
  </div>
  <textarea id="places-export-text" rows="12" readonly spellcheck="false" aria-label="Trip-planning prompt"></textarea>
  <div class="places-export-actions">
    <button type="button" class="tag" id="places-export-copy">Copy prompt</button>
    <button type="button" class="tag" id="places-export-kml">Download .kml for Google My Maps</button>
  </div>
  <p class="muted places-export-hint">The prompt takes this view to ChatGPT, Claude, or wherever you plan trips. The .kml imports at <a href="https://mymaps.google.com">Google My Maps</a> (Create a map → Import) and opens in Google Earth &amp; friends.</p>
</div>

{%- comment -%}Leaflet 1.9.4 + Leaflet.markercluster 1.5.3, vendored
(assets/vendor/leaflet) rather than CDN-loaded so the page has one fewer
third-party dependency; only the CARTO basemap tiles are fetched
cross-origin. Cluster badges are styled in _sass/_places.scss (the plugin's
Default.css is deliberately not shipped).{%- endcomment -%}
<link rel="stylesheet" href="{{ site.baseurl }}/assets/vendor/leaflet/leaflet.css" />
<link rel="stylesheet" href="{{ site.baseurl }}/assets/vendor/leaflet/MarkerCluster.css" />
<script src="{{ site.baseurl }}/assets/vendor/leaflet/leaflet.js"></script>
<script src="{{ site.baseurl }}/assets/vendor/leaflet/leaflet.markercluster.js"></script>
<script src="{{ site.baseurl }}/assets/js/places-map.js"></script>

<script>
  (function () {
    var lib = document.getElementById('places-library');
    if (!lib) return;
    var rows = Array.prototype.slice.call(lib.querySelectorAll('.places-list tbody tr'));
    var tripRows = Array.prototype.slice.call(lib.querySelectorAll('.places-trips tbody tr'));
    var viewBtns = document.querySelectorAll('.media-view-btn');
    var destWrap = document.querySelector('.places-dest');
    var nodeBtns = Array.prototype.slice.call(destWrap.querySelectorAll('.places-node'));
    var tierRows = Array.prototype.slice.call(destWrap.querySelectorAll('.places-tier'));
    var crumbs = destWrap.querySelector('.places-crumbs');
    var picked = destWrap.querySelector('.places-picked');
    var clearBtn = document.getElementById('places-clear');
    var typeSelect = document.getElementById('places-type');
    var ratingSelect = document.getElementById('places-rating');
    var visitedSelect = document.getElementById('places-visited');
    var sortSelect = document.getElementById('places-sort');
    var mapNote = document.querySelector('.places-map-note');
    var emptyNote = document.querySelector('.places-empty');

    // ---- The destination tree, read off the chips ----
    // The markup is the index: each chip knows its slug, tier and parent, so
    // the script never needs a duplicate copy of site.data.places_tree.
    var NODES = {};
    nodeBtns.forEach(function (b) {
      NODES[b.dataset.node] = {
        slug: b.dataset.node,
        name: b.dataset.name,
        parent: b.dataset.parent || null,
        el: b,
        kids: []
      };
    });
    Object.keys(NODES).forEach(function (slug) {
      var p = NODES[slug].parent;
      if (p && NODES[p]) NODES[p].kids.push(NODES[slug]);
    });

    var TYPES = { all: 1 };
    if (typeSelect) Array.prototype.forEach.call(typeSelect.options, function (o) { TYPES[o.value] = 1; });
    var RATINGS = { all: 1 };
    if (ratingSelect) Array.prototype.forEach.call(ratingSelect.options, function (o) { RATINGS[o.value] = 1; });
    var VISITED = { all: 1 };
    if (visitedSelect) Array.prototype.forEach.call(visitedSelect.options, function (o) { VISITED[o.value] = 1; });
    var VIEWS = { list: 1, map: 1 };
    var SORTS = { rating: 1, visits: 1, date: 1, az: 1 };

    // Selected destination nodes, in the order they were picked (the export
    // title reads back in that order). Empty means Everywhere.
    var selection = [];
    // The level the chip row is showing: a node slug, or null for the
    // countries. Navigation only — it never changes what's filtered.
    var level = null;
    var currentType = 'all';
    // The one filter that doesn't start wide open — see the toolbar comment.
    var DEFAULT_RATING = '5';
    var currentRating = ratingSelect ? ratingSelect.value : DEFAULT_RATING;
    var currentVisited = 'all';
    var currentView = 'list';
    var ready = false;

    // ---- Recency ----
    // Rows carry data-date = last_visit (YYYY-MM-DD), so the cutoff is just
    // another YYYY-MM-DD string and the compare stays a lexicographic one —
    // no Date parsing, no timezone drift. A venue with no recorded visit
    // can't be shown to be recent, so it drops out of any scoped view.
    function visitedCutoff() {
      if (currentVisited === 'all') return null;
      var years = parseInt(currentVisited, 10);
      if (!years) return null;
      var d = new Date();
      d.setFullYear(d.getFullYear() - years);
      var pad = function (n) { return (n < 10 ? '0' : '') + n; };
      return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
    }

    function withinScope(row, cutoff) {
      return !cutoff || (row.dataset.date && row.dataset.date >= cutoff);
    }

    // ---- Rating ----
    // data-rating is 0 for an unrated venue, so the same comparison that
    // enforces the floor also drops the unrated out of a scoped view — only
    // "Any" brings them back.
    function meetsRating(row) {
      if (currentRating === 'all') return true;
      return (+row.dataset.rating || 0) >= +currentRating;
    }

    // ---- Destination tree ----
    function isSelected(slug) { return selection.indexOf(slug) !== -1; }

    function ancestors(slug) {
      var out = [];
      var n = NODES[slug];
      while (n && n.parent) { out.push(n.parent); n = NODES[n.parent]; }
      return out;
    }

    function descendants(slug) {
      var out = [];
      var stack = NODES[slug] ? NODES[slug].kids.slice() : [];
      while (stack.length) {
        var n = stack.pop();
        out.push(n.slug);
        stack.push.apply(stack, n.kids);
      }
      return out;
    }

    // on = this whole branch; mixed = the visitor narrowed to some of it.
    function nodeState(slug) {
      if (isSelected(slug)) return 'on';
      return descendants(slug).some(isSelected) ? 'mixed' : 'off';
    }

    // ---- Map ----
    // Built lazily on the first switch to Map view so the list stays as light
    // as every other index page. The Leaflet setup itself (tiles, clustering,
    // popups, the near-me control) lives in assets/js/places-map.js, shared
    // with the destination mini-maps; the table rows stay the single source
    // the markers are built from.
    var mapView = null;

    function initMap() {
      if (mapView) return true;
      if (!window.PlacesMap) {
        var el = document.getElementById('places-map');
        if (el) el.innerHTML = '<p class="muted places-map-fallback">The map couldn’t load — the list above has everything.</p>';
        return false;
      }
      mapView = PlacesMap.create(document.getElementById('places-map'), rows, {
        locate: true,
        // Popup place names become jump controls, same as the list's "Where".
        destLinks: true,
        // Trips pin alongside the places and cluster with them, breaking out
        // of the cluster at a lower zoom — see assets/js/places-map.js.
        trips: tripRows
      });
      return true;
    }

    function syncMarkers(focusSlug) {
      if (!mapView) return;
      var res = mapView.sync(focusSlug);
      if (mapNote) {
        mapNote.hidden = res.unpinned === 0;
        mapNote.textContent = res.unpinned === 1
          ? '1 place here has no pin yet — it’s in the list view.'
          : res.unpinned + ' places here have no pins yet — they’re in the list view.';
      }
    }

    // ---- Destination selection ----
    // Clicking a chip toggles its branch. Two rules make multi-select and
    // drill-down coexist:
    //
    //   * Picking a node inside one you'd already selected *narrows* — "all of
    //     Italy" becomes "just Florence" — instead of un-checking Florence out
    //     of Italy, which is never what you meant. Italy then shows as mixed,
    //     and clicking it again re-selects the whole country.
    //   * Picking a node that contains selected ones subsumes them, so the
    //     selection never holds a node and its own descendant.
    //
    // Everything else is a plain toggle, so Florence + Milan + Tokyo compose.
    function toggleNode(slug) {
      if (!NODES[slug]) return;
      if (isSelected(slug)) {
        selection = selection.filter(function (s) { return s !== slug; });
      } else {
        var anc = ancestors(slug).filter(isSelected);
        var desc = descendants(slug);
        selection = selection.filter(function (s) {
          return anc.indexOf(s) === -1 && desc.indexOf(s) === -1;
        });
        selection.push(slug);
      }
      applyDest();
    }

    function renderChips() {
      nodeBtns.forEach(function (b) {
        var slug = b.dataset.node;
        var state = nodeState(slug);
        b.classList.toggle('is-active', state === 'on');
        b.classList.toggle('is-mixed', state === 'mixed');
        b.setAttribute('aria-pressed', state === 'on' ? 'true' : state === 'mixed' ? 'mixed' : 'false');
        // One level at a time: the level's own chip (leading, so the whole
        // branch can be re-picked) and its children.
        var isLevel = slug === level;
        b.classList.toggle('is-level', isLevel);
        b.classList.toggle('has-kids', NODES[slug].kids.length > 0 && !isLevel);
        b.hidden = !(isLevel || (b.dataset.parent || null) === level);
      });
      clearBtn.hidden = level !== null;
      clearBtn.classList.toggle('is-active', selection.length === 0);
      clearBtn.setAttribute('aria-pressed', String(selection.length === 0));
      renderCrumbs();
      renderPicked();
      revealSelected();
    }

    function renderCrumbs() {
      crumbs.hidden = level === null;
      crumbs.innerHTML = '';
      if (level === null) return;
      var trail = ancestors(level).reverse();
      var steps = [{ slug: '', name: 'All destinations' }].concat(trail.map(function (s) { return NODES[s]; }));
      steps.forEach(function (n) {
        var btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'places-crumb';
        btn.dataset.level = n.slug;
        btn.textContent = n.name;
        crumbs.appendChild(btn);
        crumbs.appendChild(document.createTextNode(' › '));
      });
      var here = document.createElement('span');
      here.className = 'places-crumb-here';
      here.setAttribute('aria-current', 'location');
      here.textContent = NODES[level].name;
      crumbs.appendChild(here);
    }

    // Picks the row isn't showing (made on another level), as removable chips.
    function renderPicked() {
      var off = selection.filter(function (s) { return NODES[s].el.hidden; });
      picked.hidden = off.length === 0;
      picked.innerHTML = '';
      if (!off.length) return;
      var label = document.createElement('span');
      label.className = 'places-picked-label muted';
      label.textContent = 'Also showing';
      picked.appendChild(label);
      off.forEach(function (s) {
        var btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'tag is-active places-picked-chip';
        btn.dataset.unpick = s;
        btn.setAttribute('aria-label', 'Remove ' + NODES[s].name);
        btn.textContent = NODES[s].name + ' \u00d7';
        picked.appendChild(btn);
      });
    }

    // The level that best shows a selection: the deepest picked node's own
    // level when it has children, else the level it sits on.
    function levelFor(slug) {
      if (!slug || !NODES[slug]) return null;
      return NODES[slug].kids.length ? slug : (NODES[slug].parent || null);
    }

    // On a narrow screen each tier is a horizontal rail (see _places.scss), so
    // the branch you just opened can sit off to the right, out of sight. Nudge
    // each rail to its first on/mixed chip. Measured off bounding rects rather
    // than offsetLeft, which is relative to the offset parent and not the rail;
    // no-ops on desktop, where the rows wrap instead of scrolling.
    function revealSelected() {
      tierRows.forEach(function (row) {
        if (level !== null) { row.scrollLeft = 0; return; }
        if (row.hidden || row.scrollWidth <= row.clientWidth) return;
        var chip = null;
        Array.prototype.some.call(row.querySelectorAll('.places-node'), function (b) {
          if (b.hidden || !(b.classList.contains('is-active') || b.classList.contains('is-mixed'))) return false;
          chip = b;
          return true;
        });
        if (!chip) return;
        var c = chip.getBoundingClientRect();
        var r = row.getBoundingClientRect();
        if (c.left < r.left || c.right > r.right) row.scrollLeft += c.left - r.left - 12;
      });
    }

    // Counts are live against the *other* filters (type, rating and visited),
    // so "Poland 4" drops to "Poland 0" under Hotels — or under a visit window
    // or a rating floor Poland falls outside of — rather than promising places
    // that aren't there. A zero branch dims but stays clickable.
    function renderCounts() {
      var tally = {};
      var cutoff = visitedCutoff();
      rows.forEach(function (row) {
        if (currentType !== 'all' && row.dataset.type !== currentType) return;
        if (!meetsRating(row)) return;
        if (!withinScope(row, cutoff)) return;
        (row.dataset.path || '').split(' ').forEach(function (s) {
          if (s) tally[s] = (tally[s] || 0) + 1;
        });
      });
      nodeBtns.forEach(function (b) {
        var n = tally[b.dataset.node] || 0;
        var badge = b.querySelector('.places-node-n');
        if (badge) badge.textContent = n;
        b.classList.toggle('is-empty', n === 0);
      });
    }

    function applyDest(focusSlug) {
      renderChips();
      renderCounts();
      applyVisibility(focusSlug);
      updateUrl();
    }

    // ---- Filters / views (same pattern as /media/) ----
    function updateUrl() {
      if (!ready) return;
      var params = new URLSearchParams();
      if (selection.length) params.set('dest', selection.join(','));
      if (currentType !== 'all') params.set('type', currentType);
      // Written whenever it differs from the default floor, so ?rating=all is
      // a real (and shareable) state rather than an absent param.
      if (currentRating !== DEFAULT_RATING) params.set('rating', currentRating);
      if (currentVisited !== 'all') params.set('visited', currentVisited);
      if (currentView !== 'list') params.set('view', currentView);
      var sort = sortSelect ? sortSelect.value : 'rating';
      if (sort !== 'rating') params.set('sort', sort);
      var qs = params.toString();
      history.replaceState(null, '', location.pathname + (qs ? '?' + qs : '') + location.hash);
      refreshExport();
    }

    // ---- Export: take the current filtered view with you ----
    // Two takeaways, both named from the active filters ("Coop's Guide to
    // Bars + Cocktails in Cobble Hill"): a copyable trip-planning prompt for
    // whatever LLM the visitor uses, and a .kml of the pinned venues that
    // imports into Google My Maps / Google Earth. Built entirely from the
    // visible table rows, so it always matches what's on screen.
    var exportBtn = document.getElementById('places-export-btn');
    var exportPanel = document.getElementById('places-export');
    var exportTitle = document.getElementById('places-export-title');
    var exportCount = document.getElementById('places-export-count');
    var exportText = document.getElementById('places-export-text');
    var exportCopy = document.getElementById('places-export-copy');
    var exportKml = document.getElementById('places-export-kml');

    function visibleRows() {
      // Query the live DOM (not the load-time `rows` array) so the export
      // follows the current sort order too.
      return Array.prototype.slice.call(lib.querySelectorAll('.places-list tbody tr:not(.is-hidden)'));
    }

    function rowName(row) {
      var a = row.querySelector('.index-title a');
      return a ? a.textContent.trim() : '';
    }

    // "Florence", "Florence & Milan", "Florence, Milan & Tokyo" — every
    // selected node has a chip, so the names come straight off them.
    function destLabel() {
      var names = selection.map(function (s) {
        return NODES[s] ? NODES[s].name : s.replace(/-/g, ' ');
      });
      if (!names.length) return null;
      if (names.length === 1) return names[0];
      return names.slice(0, -1).join(', ') + ' & ' + names[names.length - 1];
    }

    function typeLabel() {
      if (!typeSelect || typeSelect.value === 'all') return null;
      return typeSelect.options[typeSelect.selectedIndex].textContent.trim();
    }

    function visitedLabel() {
      if (!visitedSelect || currentVisited === 'all') return null;
      return visitedSelect.options[visitedSelect.selectedIndex].textContent.trim().toLowerCase();
    }

    // "5+" / "7" — null when the floor is off. Read off the option so the
    // label and the control can never disagree.
    function ratingLabel() {
      if (!ratingSelect || currentRating === 'all') return null;
      return ratingSelect.options[ratingSelect.selectedIndex].textContent.trim();
    }

    // "2025-09-13" → "September 2025". Kept off Date parsing (a bare
    // YYYY-MM-DD is UTC, which slides a day back in western timezones).
    var MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    function prettyDate(iso) {
      var m = /^(\d{4})-(\d{2})/.exec(iso || '');
      return m ? MONTHS[+m[2] - 1] + ' ' + m[1] : null;
    }

    function guideTitle() {
      var t = typeLabel();
      var d = destLabel();
      if (t && d) return 'Coop’s Guide to ' + t + ' in ' + d;
      if (t) return 'Coop’s Guide to ' + t;
      if (d) return 'Coop’s Guide to ' + d;
      return 'Coop’s Favorite Places';
    }

    function promptEntry(row, i) {
      var d = row.dataset;
      var name = rowName(row);
      var head = (i + 1) + '. ' + name;
      var meta = [];
      if (d.typename) meta.push(d.typename);
      if (d.where) meta.push(d.where);
      if (meta.length) head += ' — ' + meta.join(' · ');
      var lines = [head];
      var facts = [];
      if (+d.rating > 0) facts.push('Coop’s rating: ' + d.rating + '/7');
      if (+d.visits > 0) facts.push(d.visits + (+d.visits === 1 ? ' visit' : ' visits'));
      var last = prettyDate(d.date);
      if (last) facts.push('last visit ' + last);
      if (facts.length) lines.push('   ' + facts.join(' · '));
      if (d.desc) lines.push('   ' + d.desc);
      if (d.lat) lines.push('   Coordinates: ' + (+d.lat).toFixed(5) + ', ' + (+d.lng).toFixed(5));
      lines.push('   Google Maps: https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(name + (d.where ? ', ' + d.where : '')));
      lines.push('   Coop’s notes: ' + location.origin + d.url);
      return lines.join('\n');
    }

    function buildPrompt(title, list) {
      var d = destLabel();
      var v = visitedLabel();
      // The filters are part of what the list *is*, so they travel with it:
      // an LLM handed this should know the set is already pre-screened.
      var quals = [];
      if (v) quals.push('each one he’s visited in the ' + v);
      if (currentRating !== 'all') {
        quals.push(currentRating === '7'
          ? 'all rated a perfect 7 out of 7'
          : 'all rated ' + currentRating + ' out of 7 or better');
      }
      return [
        title,
        '',
        'A hand-picked list from Cooper Smith’s site — live version: ' + location.href,
        '',
        'You are my trip-planning assistant. Below are ' + list.length + ' places Coop recommends' + (d ? ' in ' + d : '') + (quals.length ? ', ' + quals.join(', ') : '') + '. Help me make the most of them: answer questions about them, build an itinerary, or help me save them to my maps app of choice. Ratings are Coop’s own, out of 7; the visit count is how many times he’s actually been, which is a strong signal, and the last-visit date tells you how current the recommendation is.',
        ''
      ].join('\n') + '\n' + list.map(promptEntry).join('\n\n') + '\n';
    }

    function xmlEscape(s) {
      return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
    }

    function buildKml(title, list) {
      var marks = list.filter(function (r) { return r.dataset.lat; }).map(function (row) {
        var d = row.dataset;
        var bits = [];
        if (d.typename) bits.push(d.typename + (d.where ? ' · ' + d.where : ''));
        if (+d.rating > 0) bits.push('Coop’s rating: ' + d.rating + '/7');
        if (+d.visits > 0) bits.push(d.visits + (+d.visits === 1 ? ' visit' : ' visits'));
        var last = prettyDate(d.date);
        if (last) bits.push('Last visit: ' + last);
        if (d.desc) bits.push(d.desc);
        bits.push(location.origin + d.url);
        return '    <Placemark>\n' +
          '      <name>' + xmlEscape(rowName(row)) + '</name>\n' +
          '      <description>' + xmlEscape(bits.join('\n')) + '</description>\n' +
          '      <Point><coordinates>' + d.lng + ',' + d.lat + '</coordinates></Point>\n' +
          '    </Placemark>';
      });
      return '<?xml version="1.0" encoding="UTF-8"?>\n' +
        '<kml xmlns="http://www.opengis.net/kml/2.2">\n  <Document>\n' +
        '    <name>' + xmlEscape(title) + '</name>\n' +
        marks.join('\n') + '\n  </Document>\n</kml>\n';
    }

    function slugifyTitle(s) {
      return s.toLowerCase().replace(/['’]/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
    }

    function refreshExport() {
      if (!exportPanel || exportPanel.hidden) return;
      var list = visibleRows();
      var title = guideTitle();
      var pinned = list.filter(function (r) { return r.dataset.lat; }).length;
      exportTitle.textContent = title;
      exportCount.textContent = list.length + (list.length === 1 ? ' place' : ' places') +
        (pinned < list.length ? ' · ' + pinned + ' mappable' : '');
      exportText.value = list.length ? buildPrompt(title, list) : 'Nothing matches these filters.';
      if (exportCopy) exportCopy.disabled = !list.length;
      if (exportKml) exportKml.disabled = !pinned;
    }

    if (exportBtn && exportPanel) {
      exportBtn.addEventListener('click', function () {
        exportPanel.hidden = !exportPanel.hidden;
        exportBtn.classList.toggle('is-active', !exportPanel.hidden);
        exportBtn.setAttribute('aria-expanded', String(!exportPanel.hidden));
        refreshExport();
      });
      exportText.addEventListener('focus', function () { exportText.select(); });
      exportCopy.addEventListener('click', function () {
        var done = function () {
          exportCopy.textContent = 'Copied ✓';
          setTimeout(function () { exportCopy.textContent = 'Copy prompt'; }, 1600);
        };
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(exportText.value).then(done, function () { exportText.select(); });
        } else {
          exportText.select();
          try { document.execCommand('copy'); done(); } catch (e) {}
        }
      });
      exportKml.addEventListener('click', function () {
        var title = guideTitle();
        var blob = new Blob([buildKml(title, visibleRows())], { type: 'application/vnd.google-earth.kml+xml' });
        var a = document.createElement('a');
        a.href = URL.createObjectURL(blob);
        a.download = slugifyTitle(title) + '.kml';
        document.body.appendChild(a);
        a.click();
        a.remove();
        setTimeout(function () { URL.revokeObjectURL(a.href); }, 5000);
      });
    }

    // A row carries its whole ancestry in data-path ("united-states
    // new-york-city cobble-hill"), so one `indexOf` answers for every tier:
    // "United States", "New York City" and "Cobble Hill" all match this row,
    // and any one selected node matching is enough.
    function matchesDest(row) {
      if (!selection.length) return true;
      var path = (row.dataset.path || '').split(' ');
      return selection.some(function (s) { return path.indexOf(s) !== -1; });
    }

    // The rating floor is on by default, so it's the likeliest reason a view
    // came up empty — name whichever scopes are active rather than leaving the
    // visitor to guess which one to widen.
    function emptyMessage() {
      var v = visitedLabel();
      var r = ratingLabel();
      if (v && r) return 'Nothing here rated ' + r + ' that I’ve been to in the ' + v + ' — try widening either filter.';
      if (r) return 'Nothing here rated ' + r + ' — try a lower rating.';
      if (v) return 'Nothing here I’ve been to in the ' + v + ' — try a wider visit window.';
      return 'Nothing matches these filters.';
    }

    function applyVisibility(focusSlug) {
      var cutoff = visitedCutoff();
      var shown = 0;
      rows.forEach(function (row) {
        var hide = !matchesDest(row);
        if (!hide && currentType !== 'all' && row.dataset.type !== currentType) hide = true;
        if (!hide && !meetsRating(row)) hide = true;
        if (!hide && !withinScope(row, cutoff)) hide = true;
        row.classList.toggle('is-hidden', hide);
        if (!hide) shown++;
      });
      // Trips follow the destination filter — their data-path is built from
      // the same tree — but drop out under a Type, which scopes the view to
      // one kind of place, and a trip isn't a kind of place. The rating floor
      // is out for the same reason and matters more: a trip has no rating, so
      // applying it would hide every trip pin the moment the page loads —
      // the floor starts at 5+, not at "all". They *do* honour the visit
      // window: a trip carries its own end date as data-date, so "past 2
      // years" hiding a 2017 venue while leaving a 2017 trip pinned beside it
      // would be the map contradicting itself.
      tripRows.forEach(function (row) {
        row.classList.toggle('is-hidden',
          currentType !== 'all' || !matchesDest(row) || !withinScope(row, cutoff));
      });

      {%- comment -%}Counted on venues alone: the message is about the list,
      and the list is places.{%- endcomment -%}
      if (emptyNote) {
        emptyNote.hidden = shown > 0;
        emptyNote.textContent = emptyMessage();
      }
      syncMarkers(focusSlug);
    }

    function setView(view, persist, focusSlug) {
      currentView = view;
      lib.classList.remove('view-list', 'view-map');
      lib.classList.add('view-' + view);
      viewBtns.forEach(function (b) { b.classList.toggle('is-active', b.dataset.view === view); });
      if (view === 'map' && initMap()) {
        mapView.map.invalidateSize();
        syncMarkers(focusSlug);
      }
      if (persist !== false) { try { localStorage.setItem('placesView', view); } catch (e) {} }
      updateUrl();
    }

    // Clicking a place name — in the list's "Where" column or in a map popup
    // — filters to that destination and swings the map to it. It replaces the
    // selection rather than adding to it: it's a "take me there" gesture, and
    // the drill-down rows are how you build a set. The whole point is the map
    // move, so it switches to Map view when you're in the list.
    function jumpToDest(slug) {
      if (!slug || !NODES[slug]) return;
      if (mapView) mapView.map.closePopup();
      selection = [slug];
      level = levelFor(slug);
      applyDest(); // in map view this already refits to the new pin set
      if (currentView !== 'map') setView('map');
    }

    lib.addEventListener('click', function (e) {
      var el = e.target.closest && e.target.closest('[data-dest-jump]');
      if (!el) return;
      e.preventDefault();
      jumpToDest(el.getAttribute('data-dest-jump'));
    });

    viewBtns.forEach(function (b) { b.addEventListener('click', function () { setView(b.dataset.view); }); });
    destWrap.addEventListener('click', function (e) {
      var crumb = e.target.closest && e.target.closest('.places-crumb');
      if (crumb) { level = crumb.dataset.level || null; renderChips(); return; }
      var unpick = e.target.closest && e.target.closest('[data-unpick]');
      if (unpick) { toggleNode(unpick.dataset.unpick); return; }
      var chip = e.target.closest && e.target.closest('.places-node');
      if (!chip) return;
      var slug = chip.dataset.node;
      // Tapping into a destination with places inside opens its level, unless
      // the tap just un-picked it.
      if (slug !== level && NODES[slug].kids.length) {
        toggleNode(slug);
        if (nodeState(slug) !== 'off') { level = slug; renderChips(); }
        return;
      }
      toggleNode(slug);
    });
    clearBtn.addEventListener('click', function () { selection = []; level = null; applyDest(); });
    if (typeSelect) typeSelect.addEventListener('change', function () {
      currentType = typeSelect.value;
      renderCounts();
      applyVisibility();
      updateUrl();
    });
    if (ratingSelect) ratingSelect.addEventListener('change', function () {
      currentRating = ratingSelect.value;
      renderCounts();
      applyVisibility();
      updateUrl();
    });
    if (visitedSelect) visitedSelect.addEventListener('change', function () {
      currentVisited = visitedSelect.value;
      renderCounts();
      applyVisibility();
      updateUrl();
    });
    if (sortSelect) sortSelect.addEventListener('change', updateUrl);

    // ---- Initial state: URL params take precedence, then saved view ----
    var params = new URLSearchParams(location.search);
    var urlDest = params.get('dest');
    var urlType = params.get('type');
    var urlRating = params.get('rating');
    var urlVisited = params.get('visited');
    var urlView = params.get('view');
    var urlSort = params.get('sort');
    var urlFocus = params.get('focus');

    // ?dest= is a comma-separated list of node slugs; unknown ones are
    // dropped rather than emptying the page. A single-value link from before
    // the tree ("?dest=cobble-hill") still resolves — those slugs are nodes.
    if (urlDest) {
      var seenDest = {};
      selection = urlDest.split(',').map(function (s) { return s.trim(); })
        .filter(function (s) {
          if (!NODES[s] || seenDest[s]) return false;
          seenDest[s] = 1;
          return true;
        });
    }
    if (urlType && TYPES[urlType] && typeSelect) { typeSelect.value = urlType; currentType = urlType; }
    if (urlRating && RATINGS[urlRating] && ratingSelect) { ratingSelect.value = urlRating; currentRating = urlRating; }
    if (urlVisited && VISITED[urlVisited] && visitedSelect) { visitedSelect.value = urlVisited; currentVisited = urlVisited; }

    // A ?focus= link ("See it on my map", from a venue's own note) is a "show
    // me *this* place" gesture, so the default floor must never be what hides
    // it — a venue rated 4, or not rated at all, would otherwise land on a map
    // with no pin. An explicit ?rating= in the link still wins.
    if (urlFocus && ratingSelect && !(urlRating && RATINGS[urlRating])) {
      var focused = rows.filter(function (r) { return r.dataset.slug === urlFocus; })[0];
      if (focused && !meetsRating(focused)) { ratingSelect.value = 'all'; currentRating = 'all'; }
    }

    // Set the sort value before sortable.js runs its load-time sort.
    if (sortSelect && urlSort && SORTS[urlSort]) sortSelect.value = urlSort;

    var initView = 'list';
    if (urlFocus) {
      initView = 'map'; // a focus link is a map link
    } else if (urlView && VIEWS[urlView]) {
      initView = urlView;
    } else {
      try { var saved = localStorage.getItem('placesView'); if (VIEWS[saved]) initView = saved; } catch (e) {}
    }
    if (selection.length) level = levelFor(selection[selection.length - 1]);
    renderChips();
    renderCounts();
    applyVisibility();
    setView(initView, urlView || urlFocus ? false : true, urlFocus);

    ready = true;
    updateUrl();
  })();
</script>
<script src="{{ site.baseurl }}/assets/js/sortable.js"></script>
