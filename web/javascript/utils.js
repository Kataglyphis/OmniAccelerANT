// Sets an element's text to the German, French or English message by the browser's language.
function setMessage(language, elementId, messageDe, messageEn, messageFr) {
	const element = document.getElementById(elementId);
	if (!element) {
		return;
	}
	const messages = { de: messageDe, fr: messageFr };
	element.textContent = messages[language.substring(0, 2)] || messageEn;
}
