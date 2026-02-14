import boui from '@backoffice-ui/index';

if (!window.boui) {
    window.boui = boui;
}

if (!window.__uxmalAppBootstrapped) {
    window.__uxmalAppBootstrapped = true;

    boui.on('loaded.boui.app', () => {
        if (import.meta.env.MODE === 'development') {
            boui.logLevel?.('DEBUG');
            boui.debug('(app.js) Set level to Debug');
        }

        boui.debug('(app.js) BOUIApp Initialized');

        const searchInput = boui.get('inputs.masterLayoutSearchInputText');
        searchInput?.on('keyup', (event) => {
            if (event.key === 'Enter') {
                boui.debug('masterLayoutSearchInputText Enter:', event.target.value);
            }
        });
    });
}

const logWithPrefix = (prefix) => ({
    info: (msg, payload) => boui.info?.(`[${prefix}] ${msg}`, payload),
    warn: (msg, payload) => boui.warn?.(`[${prefix}] ${msg}`, payload),
    error: (msg, payload) => boui.error?.(`[${prefix}] ${msg}`, payload),
    debug: (msg, payload) => boui.debug?.(`[${prefix}] ${msg}`, payload),
});

export { logWithPrefix };

export default window.boui;
