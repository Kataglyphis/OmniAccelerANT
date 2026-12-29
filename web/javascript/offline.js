// Registers the offline worker once the app is up, and says when the browser has no connection. See docs/source/browser-port.md#offline
(function () {
	// A board's page is worthless without the board, and its address has no secure context.
	if (document.querySelector('meta[name="omni-host"][content="observant"]')) {
		return;
	}

	const notice = document.createElement('div');
	notice.id = 'offline-notice';
	notice.className = 'page-notice';
	notice.setAttribute('role', 'status');
	document.body.appendChild(notice);

	function showConnection() {
		if (navigator.onLine) {
			notice.textContent = '';
		} else {
			setMessage(navigator.language || 'en', 'offline-notice',
				'Offline: Bereits Geöffnetes funktioniert weiter.',
				'Offline: what you have opened still works.',
				'Hors ligne : ce que vous avez déjà ouvert fonctionne encore.');
		}
	}
	window.addEventListener('online', showConnection);
	window.addEventListener('offline', showConnection);
	showConnection();

	if (!('serviceWorker' in navigator)) {
		return;
	}
	const workers = navigator.serviceWorker;

	// The first visit's files came before the worker did, so the page names them.
	function nameLoaded() {
		if (workers.controller) {
			const loaded = performance.getEntriesByType('resource').map(function (entry) { return entry.name; });
			workers.controller.postMessage({ loaded: loaded });
		}
	}
	performance.setResourceTimingBufferSize(1000);
	window.addEventListener('flutter-first-frame', function () {
		workers.addEventListener('controllerchange', nameLoaded);
		workers.register('offline_worker.js').then(nameLoaded, function (error) {
			console.info('No offline copy of this app: ' + error.message);
		});
	}, { once: true });
})();
