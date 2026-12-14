{{flutter_js}}
{{flutter_build_config}}

// Flutter's own service worker is deprecated and unregisters itself, so it
// is left out: offline.js keeps the app working without a connection.
_flutter.loader.load();

if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('offline.js').catch((e) => console.warn('Offline support unavailable:', e));
  });
}
