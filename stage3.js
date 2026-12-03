/* AfroLinkJP v0.10 — privacy-first proximity discovery */
(() => {
  const $ = (id) => document.getElementById(id);
  let currentUser = null;
  let currentSettings = null;
  let sessionLocationAttempted = false;
  let loading = false;

  const escapeHtml = (value) => String(value ?? '').replace(/[&<>"']/g, (c) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const client = () => window.App2?.getClient?.();

  function panel(message, action = '') {
    const host = $('suggestions');
    if (!host) return;
    host.innerHTML = `<p class="nearby-intro">Find African community members around you in Japan.</p><p class="nearby-status">${escapeHtml(message)}</p>${action}`;
  }

  function renderPeople(rows) {
    const host = $('suggestions');
    if (!host) return;
    const intro = `<p class="nearby-intro">Members who enabled Nearby Discovery, grouped by approximate distance.</p>`;
    if (!rows?.length) {
      host.innerHTML = intro + `<p class="nearby-status">No nearby members are available yet. More people may appear as the community grows.</p><button class="soft nearby-action" onclick="AfroNearby.disable()">Turn off Nearby Discovery</button>`;
      return;
    }
    host.innerHTML = intro + rows.map((person) => {
      const name = escapeHtml(person.display_name || 'Member');
      const avatar = person.avatar_url ? `<img src="${escapeHtml(person.avatar_url)}" alt="" style="width:38px;height:38px;border-radius:50%;object-fit:cover">` : `<span class="avatar" style="width:38px;height:38px;display:grid;place-items:center">${escapeHtml(name.slice(0,1).toUpperCase())}</span>`;
      return `<div class="nearby-person">${avatar}<div class="grow"><b style="font-size:12px">${name}</b><div class="muted" style="font-size:11px">${escapeHtml(person.country_of_origin || 'African community')} · ${escapeHtml(person.prefecture || 'Japan')}</div></div><span class="nearby-distance">${escapeHtml(person.distance_band)}</span></div>`;
    }).join('') + `<p class="nearby-status">Distances are approximate bands. Exact coordinates and live locations are never shared.</p><button class="soft nearby-action" onclick="AfroNearby.refresh()">Refresh nearby members</button><button class="soft nearby-action" onclick="AfroNearby.disable()">Turn off Nearby Discovery</button>`;
  }

  async function fetchNearby() {
    const c = client();
    if (!c || !currentUser || !currentSettings?.nearby_enabled) return;
    const host = $('suggestions');
    if (host) host.innerHTML = `<p class="nearby-status">Finding members near you…</p>`;
    const { data, error } = await c.rpc('afrolink_nearby_members');
    if (error) {
      panel('Your browser location was received, but AfroLinkJP could not retrieve nearby members. The nearby database functions may be missing or out of date. Check the browser console for the exact Supabase error, and apply supabase/v0.10-location-stories.sql in your Supabase SQL Editor if you have not already.');
      console.error('AfroLinkJP nearby lookup failed:', {message:error.message,code:error.code,details:error.details,hint:error.hint});
      return;
    }
    renderPeople(data || []);
  }

  function requestPosition() {
    return new Promise((resolve, reject) => {
      if (!window.isSecureContext) return reject(new Error('Browser location is blocked because this page is not using HTTPS or localhost. Open AfroLinkJP through https:// or http://localhost:5500.'));
      if (!navigator.geolocation) return reject(new Error('This browser does not provide location services.'));
      navigator.geolocation.getCurrentPosition(resolve, reject, {
        enableHighAccuracy: true,
        maximumAge: 0,
        timeout: 25000
      });
    });
  }

  async function permissionMessage() {
    if (!window.isSecureContext) return 'Location permission is unavailable because this page is not a secure origin. Use HTTPS or localhost.';
    if (!navigator.permissions?.query) return 'Check the location permission in your browser site settings, then try again.';
    try {
      const status = await navigator.permissions.query({ name: 'geolocation' });
      if (status.state === 'denied') return 'Chrome currently blocks location for this site. Open the lock/tune icon beside the address bar → Site settings → Location → Allow, then reload AfroLinkJP.';
      if (status.state === 'prompt') return 'Your browser has not granted location permission yet. Choose Allow when Chrome asks.';
      return 'Location permission is allowed, but the device could not provide a position. Check Windows Location Services and try again.';
    } catch (_) {
      return 'Check the location permission in your browser site settings, then try again.';
    }
  }

  async function savePosition(position) {
    const c = client();
    const { latitude, longitude, accuracy } = position.coords;
    if (!Number.isFinite(latitude) || !Number.isFinite(longitude) || accuracy > 10000) {
      throw new Error('Your location reading is not accurate enough. Please try again near a window or outdoors.');
    }
    const { data: updated, error } = await c.rpc('afrolink_update_my_location', { p_latitude: latitude, p_longitude: longitude });
    if (error) throw error;
    if (updated === false) {
      panel('Your location was checked recently, so the 15-minute update limit prevented another write. Your existing nearby results are still available.', `<button class="soft nearby-action" onclick="AfroNearby.refresh()">Refresh nearby members</button>`);
      await fetchNearby();
      return;
    }
    panel('Your location is updated. Only approximate distance bands are shared.', `<button class="soft nearby-action" onclick="AfroNearby.refresh()">Refresh nearby members</button>`);
    await fetchNearby();
  }

  async function updateLocation(positionFromGesture = null) {
    const c = client();
    if (!c || !currentUser || !currentSettings?.nearby_enabled || loading) return;
    loading = true;
    panel('Checking your device location…');
    try {
      const position = positionFromGesture || await requestPosition();
      await savePosition(position);
    } catch (error) {
      const message = error.code === 1 ? await permissionMessage() : (error.message || 'Unable to obtain your location.');
      panel(message, `<button class="soft nearby-action" onclick="AfroNearby.updateLocation()">Try again</button><button class="soft nearby-action" onclick="AfroNearby.disable()">Turn off Nearby Discovery</button>`);
      console.warn('AfroLinkJP geolocation:', error);
    } finally {
      loading = false;
    }
  }

  async function setEnabled(enabled) {
    const c = client();
    if (!c || !currentUser) return false;
    const { error } = await c.rpc('afrolink_set_nearby_enabled', { p_enabled: enabled });
    if (error) {
      panel('Your browser granted location permission, but the server could not enable Nearby Discovery. This is a database configuration problem, not a browser permission problem. Apply supabase/v0.10-location-stories.sql in Supabase, then try again.');
      console.warn('AfroLinkJP nearby setting:', error.message);
      return false;
    }
    currentSettings = { ...(currentSettings || {}), nearby_enabled: enabled };
    return true;
  }

  async function enable() {
    if (!client() || !currentUser) return;
    if (loading) return;
    loading = true;
    panel('Asking your browser for location permission…');
    try {
      // IMPORTANT: invoke getCurrentPosition directly from the user's click, before awaiting Supabase.
      const position = await requestPosition();
      const enabled = await setEnabled(true);
      if (!enabled) return;
      await savePosition(position);
    } catch (error) {
      const message = error.code === 1 ? await permissionMessage() : (error.message || 'Unable to enable Nearby Discovery.');
      panel(message, `<button class="btn nearby-action" onclick="AfroNearby.enable()">Try again</button>`);
      console.warn('AfroLinkJP nearby enable:', error);
    } finally {
      loading = false;
    }
  }

  async function disable() {
    const ok = await setEnabled(false);
    if (ok) panel('Nearby Discovery is off. Your saved location has been deleted.', `<button class="btn nearby-action" onclick="AfroNearby.enable()">Enable Nearby Discovery</button>`);
  }

  async function initSession(detail) {
    if (detail?.event === 'TOKEN_REFRESHED') return;
    currentUser = detail?.user || null;
    currentSettings = detail?.settings || null;
    sessionLocationAttempted = false;
    if (!currentUser) {
      panel('Sign in and enable Nearby Discovery to find members around you.');
      return;
    }
    if (window.App?.refreshStories) await window.App.refreshStories();
    if (!currentSettings?.nearby_enabled) {
      panel('Nearby Discovery is optional. Turn it on to appear to other members who have also enabled it.', `<button class="btn nearby-action" onclick="AfroNearby.enable()">Enable Nearby Discovery</button><p class="nearby-status">When enabled, your location is checked when you open AfroLinkJP. You can turn it off at any time.</p>`);
      return;
    }
    if (!sessionLocationAttempted) {
      sessionLocationAttempted = true;
      await updateLocation();
    }
  }

  function refreshPanel() { if (!currentUser) return panel('Sign in and enable Nearby Discovery to find members around you.'); if (!currentSettings?.nearby_enabled) return panel('Nearby Discovery is optional. Turn it on to appear to other members who have also enabled it.', `<button class="btn nearby-action" onclick="AfroNearby.enable()">Enable Nearby Discovery</button><p class="nearby-status">When enabled, your location is checked when you open AfroLinkJP. You can turn it off at any time.</p>`); return fetchNearby(); }
  window.AfroNearby = { enable, disable, updateLocation, refresh: fetchNearby, refreshPanel };
  window.addEventListener('afrolink:session', (event) => initSession(event.detail || {}));
  document.addEventListener('DOMContentLoaded', () => {
    if (window.App2?.getUser?.()) initSession({ user: window.App2.getUser(), settings: window.App2.getSettings?.() });
  });
})();
