// Tells a browser that cannot start the app, or an in-app browser without a camera, what to do. ES5 on purpose: an old browser must be able to read it.
(function () {
	var language = (navigator.language || 'en').substring(0, 2);

	function show(textDe, textEn, textFr) {
		var texts = { de: textDe, fr: textFr };
		var notice = document.createElement('div');
		notice.id = 'browser-notice';
		notice.className = 'page-notice';
		notice.setAttribute('role', 'alert');
		notice.appendChild(document.createTextNode(texts[language] || textEn));
		document.body.appendChild(notice);
		return notice;
	}

	var starts = typeof WebAssembly === 'object' && typeof Worker === 'function' && 'noModule' in document.createElement('script');
	if (!starts) {
		var loading = document.querySelector('.loading');
		if (loading) {
			loading.parentNode.removeChild(loading);
		}
		show('Dieser Browser ist zu alt für die App. Bitte öffne sie in einem aktuellen Chrome, Edge, Firefox oder Safari.',
			'This browser is too old for the app. Please open it in a current Chrome, Edge, Firefox or Safari.',
			'Ce navigateur est trop ancien pour l\'application. Ouvrez-la dans une version récente de Chrome, Edge, Firefox ou Safari.').className += ' page-notice--alone';
		return;
	}

	var inApp = /FBAN|FBAV|FB_IAB|Instagram|LinkedInApp|Line\/|MicroMessenger|TikTok|musical_ly|; wv\)/.test(navigator.userAgent);
	if (inApp && !(navigator.mediaDevices && navigator.mediaDevices.getUserMedia)) {
		var notice = show('Der Browser dieser App hat keinen Zugriff auf die Kamera. Öffne die Seite in Safari oder Chrome. (Zum Schließen tippen.)',
			'This app\'s built-in browser cannot use the camera. Open the page in Safari or Chrome. (Tap to close.)',
			'Le navigateur de cette application n\'a pas accès à la caméra. Ouvrez la page dans Safari ou Chrome. (Touchez pour fermer.)');
		notice.addEventListener('click', function () { notice.parentNode.removeChild(notice); });
	}
})();
