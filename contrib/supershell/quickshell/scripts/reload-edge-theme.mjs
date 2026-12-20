// Hot-reload the Supershell theme extension in a running Edge instance
// started by launch-edge.sh (which passes --remote-debugging-port=0).
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const userData = process.env.EDGE_USER_DATA_DIR || path.join(os.homedir(), ".config/microsoft-edge");
const portFile = path.join(userData, "DevToolsActivePort");
const ext = process.env.SUPERSHELL_EDGE_THEME_DIR || path.join(os.homedir(), ".local/share/supershell/edge-theme");

if (!fs.existsSync(portFile) || typeof WebSocket !== "function")
    process.exit(0);

const lines = fs.readFileSync(portFile, "utf8").trim().split(/\r?\n/);
const port = parseInt(lines[0] || "", 10);
const wsPath = lines[1] || "";
if (!Number.isInteger(port) || !wsPath.startsWith("/devtools/"))
    process.exit(0);

const timer = setTimeout(() => process.exit(0), 800);
try {
    const ws = new WebSocket(`ws://127.0.0.1:${port}${wsPath}`);
    ws.onopen = () => ws.send(JSON.stringify({
        id: 1,
        method: "Extensions.loadUnpacked",
        params: { path: ext },
    }));
    ws.onmessage = ev => {
        try {
            const msg = JSON.parse(ev.data);
            if (msg.id === 1) {
                clearTimeout(timer);
                ws.close();
                process.exit(0);
            }
        } catch {}
    };
    ws.onerror = () => { clearTimeout(timer); process.exit(0); };
} catch {
    process.exit(0);
}
