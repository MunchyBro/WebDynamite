import { useState } from "react";
import { Channel, invoke } from "@tauri-apps/api/core";
import { Download, RefreshCw, ShieldCheck } from "lucide-react";

type UpdateMetadata = {
  version: string;
  currentVersion: string;
  date: string | null;
  body: string | null;
};
type UpdateProgress = {
  downloaded: number;
  contentLength: number | null;
  finished: boolean;
};

function formatBytes(value: number): string {
  if (value < 1024) return `${value} B`;
  if (value < 1024 * 1024) return `${(value / 1024).toFixed(1)} KB`;
  return `${(value / (1024 * 1024)).toFixed(1)} MB`;
}

export default function UpdateManager() {
  const [update, setUpdate] = useState<UpdateMetadata | null>(null);
  const [checked, setChecked] = useState(false);
  const [checking, setChecking] = useState(false);
  const [installing, setInstalling] = useState(false);
  const [progress, setProgress] = useState<UpdateProgress | null>(null);
  const [error, setError] = useState("");

  const check = async () => {
    setChecking(true);
    setError("");
    setUpdate(null);
    setProgress(null);
    try {
      const result = await invoke<UpdateMetadata | null>("check_for_updates");
      setUpdate(result);
      setChecked(true);
    } catch (reason) {
      setError(String(reason));
    } finally {
      setChecking(false);
    }
  };

  const install = async () => {
    setInstalling(true);
    setError("");
    const channel = new Channel<UpdateProgress>();
    channel.onmessage = event => setProgress(event);
    try {
      await invoke("install_app_update", { onEvent: channel });
    } catch (reason) {
      setError(String(reason));
      setInstalling(false);
    }
  };

  const percent = progress?.contentLength && progress.contentLength > 0
    ? Math.min(100, Math.round(progress.downloaded / progress.contentLength * 100))
    : null;

  return <div className="panel settings-panel">
    <div className="panel-head">
      <div><h2>Software updates</h2><p>Check for verified WebDynamite releases.</p></div>
      <ShieldCheck size={18} className="muted" />
    </div>
    <p className="field-help">Update packages must pass Tauri's cryptographic signature verification before installation. Windows upgrades use the signed NSIS installer and preserve managed ProgramData data.</p>
    {update ? <div className="diagnostic-row">
      <span>UPDATE AVAILABLE</span><b className="diag-good">Version {update.version}</b>
      {update.body && <small>{update.body}</small>}
      {update.date && <small>Published {new Date(update.date).toLocaleString()}</small>}
    </div> : checked && !error ? <p className="success-label">You're running the latest available version.</p> : null}
    {progress && <div className="diagnostic-row">
      <span>DOWNLOAD PROGRESS</span><b>{formatBytes(progress.downloaded)}{progress.contentLength ? ` / ${formatBytes(progress.contentLength)}` : ""}</b>
      {percent !== null && <progress value={percent} max={100} />}
      <small>{progress.finished ? "Download complete. The verified installer is being launched." : "Downloading and verifying the signed update…"}</small>
    </div>}
    {error && <p className="backup-warning">{error}</p>}
    <div className="settings-actions">
      <button className="outline" disabled={checking || installing} onClick={check}><RefreshCw size={14}/>{checking ? "Checking…" : "Check for updates"}</button>
      {update && <button className="primary" disabled={checking || installing} onClick={install}><Download size={14}/>{installing ? "Installing…" : "Download and install"}</button>}
    </div>
  </div>;
}
