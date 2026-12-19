/* Nor’easter 93 in a window of its own. The game is the same files as the web page */
const { app, BrowserWindow, Menu, shell } = require('electron');
const path = require('path');

/* laptops with two graphics chips: use the fast one */
app.commandLine.appendSwitch('force_high_performance_gpu');
if (!app.requestSingleInstanceLock()) app.quit();

let win;
const open = () => {
  win = new BrowserWindow({
    width: 1440, height: 900, minWidth: 900, minHeight: 600,
    title: 'Nor’easter 93', backgroundColor: '#4d5253', show: false,
    icon: path.join(__dirname, 'icon.png'),
    webPreferences: { contextIsolation: true, sandbox: true, nodeIntegration: false, backgroundThrottling: true }
  });
  win.once('ready-to-show', () => win.show());
  win.loadFile(path.join(__dirname, 'game', 'index.html'));
  /* the credits link to web pages: those open in the normal browser, and nothing else leaves the game */
  win.webContents.setWindowOpenHandler(({ url }) => { if (/^https:\/\//.test(url)) shell.openExternal(url); return { action: 'deny' }; });
  win.webContents.on('will-navigate', (e, url) => { if (url !== win.webContents.getURL()) e.preventDefault(); });
  win.webContents.on('before-input-event', (e, k) => {
    if (k.type === 'keyDown' && k.key === 'F11') { win.setFullScreen(!win.isFullScreen()); e.preventDefault(); }
  });
};

/* a short menu: the usual one has shortcuts (reload, zoom, close) that are easy to hit while playing */
const mac = process.platform === 'darwin';
Menu.setApplicationMenu(mac ? Menu.buildFromTemplate([
  { label: 'Nor’easter 93', submenu: [{ role: 'about' }, { type: 'separator' }, { role: 'hide' }, { role: 'quit' }] },
  { label: 'Window', submenu: [{ role: 'togglefullscreen' }, { role: 'minimize' }] }
]) : null);

app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
app.on('window-all-closed', () => app.quit());
app.whenReady().then(open);
