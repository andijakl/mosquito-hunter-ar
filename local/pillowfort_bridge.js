// Replaces Pillowfort's storage when the game runs outside of Pillowfort: scores and settings are
// kept in the local storage of the browser. The interface is defined by pillowfort/storage.gd and
// pillowfort/gamepad.gd. local/build_web.sh adds this file to the web build.
(() => {
	const BRIDGE = 'pillowfortGodotBridge';
	if (window[BRIDGE]) return; // Running in Pillowfort

	const PREFIX = 'mosquito-hunter-ar:';
	const DEFAULT_INTERVAL_MS = 10000;
	const MIN_INTERVAL_MS = 1000;

	const storedKeys = () => Object.keys(localStorage)
		.filter((key) => key.startsWith(PREFIX))
		.map((key) => key.slice(PREFIX.length));

	const write = (key, value) => localStorage.setItem(PREFIX + key, JSON.stringify(value));

	const methods = {
		get({ key, defaultValue = null }) {
			const json = localStorage.getItem(PREFIX + key);
			return json === null ? defaultValue : JSON.parse(json);
		},
		set({ key, value }) {
			write(key, value);
			return value;
		},
		delete({ key }) {
			localStorage.removeItem(PREFIX + key);
			return null;
		},
		clear() {
			storedKeys().forEach((key) => localStorage.removeItem(PREFIX + key));
			return null;
		},
		keys: storedKeys,
	};

	const autoSaves = new Map();
	let nextId = 1;

	function autoSave({ callback, key }, reason) {
		callback(reason, {
			submit(json) {
				try {
					const data = JSON.parse(json);
					const entries = key ? { [key]: data } : data;
					Object.entries(entries ?? {}).forEach(([name, value]) => write(name, value));
				} catch (error) {
					console.warn('Auto-save failed:', error);
				}
			},
		});
	}

	window[BRIDGE] = {
		storageCall(method, argsJson, callback) {
			let result;
			try {
				if (!Object.hasOwn(methods, method)) throw new Error(`Unknown storage method: ${method}`);
				result = { ok: true, data: methods[method](JSON.parse(argsJson)), error: '' };
			} catch (error) {
				// For example, if the browser blocks local storage: the game continues without saving
				console.warn('Storage failed:', error);
				result = { ok: false, data: null, error: String(error) };
			}
			setTimeout(() => callback(JSON.stringify(result)));
		},

		storageSubscribeAutoSave(optionsJson, callback) {
			const { key, intervalMs = DEFAULT_INTERVAL_MS } = JSON.parse(optionsJson) ?? {};
			const id = nextId++;
			const entry = { callback, key, timer: 0 };
			if (intervalMs > 0) {
				entry.timer = setInterval(() => autoSave(entry, 'interval'), Math.max(MIN_INTERVAL_MS, intervalMs));
			}
			autoSaves.set(id, entry);
			return id;
		},

		storageUnsubscribeAutoSave(id) {
			clearInterval(autoSaves.get(id)?.timer);
			autoSaves.delete(id);
		},

		gamepadSetControls() {}, // The game has its own touch controls
	};

	document.addEventListener('visibilitychange', () => {
		if (document.visibilityState === 'hidden') autoSaves.forEach((entry) => autoSave(entry, 'hidden'));
	});
	window.addEventListener('pagehide', () => autoSaves.forEach((entry) => autoSave(entry, 'pagehide')));
})();
