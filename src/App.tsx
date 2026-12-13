/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import { useMemo, useState } from 'react';
import JSZip from 'jszip';
import { Check, Copy, Download, FileCode2, FolderTree } from 'lucide-react';

const godotFiles = import.meta.glob(
  ['/project.godot', '/scripts/**/*.gd', '/scenes/**/*.tscn', '/resources/**/*.tres'],
  { query: '?raw', import: 'default', eager: true }
) as Record<string, string>;

const PLACEHOLDER_DIRS = [
  'scenes/vehicles',
  'scenes/npcs',
  'scenes/missions',
  'scripts/systems',
  'scripts/ai',
  'resources/missions',
  'resources/vehicles',
  'resources/npcs',
  'assets/placeholders',
  'addons',
];

export default function App() {
  const paths = useMemo(() => Object.keys(godotFiles).sort(), []);
  const [selectedPath, setSelectedPath] = useState<string>(paths[0] ?? '/project.godot');
  const [copied, setCopied] = useState(false);
  const [downloading, setDownloading] = useState(false);

  const selectedContent = godotFiles[selectedPath] ?? '';

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(selectedContent);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      // Clipboard API unavailable in restricted iframe contexts
    }
  };

  const handleDownloadZip = async () => {
    if (downloading) return;
    setDownloading(true);
    try {
      const zip = new JSZip();
      for (const [filePath, content] of Object.entries(godotFiles)) {
        zip.file(filePath.replace(/^\//, ''), content);
      }
      for (const dir of PLACEHOLDER_DIRS) {
        zip.file(`${dir}/.gitkeep`, '');
      }
      const blob = await zip.generateAsync({ type: 'blob' });
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = 'district-zero-godot4.zip';
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      setTimeout(() => URL.revokeObjectURL(url), 1000);
    } finally {
      setDownloading(false);
    }
  };

  return (
    <div className="flex h-screen w-screen flex-col bg-slate-950 text-slate-100">
      <header className="flex items-center justify-between border-b border-slate-800 px-5 py-3">
        <div className="flex items-center gap-3">
          <FolderTree className="h-5 w-5 text-sky-400" />
          <div>
            <h1 className="text-sm font-semibold tracking-wide text-slate-100">
              DISTRICT ZERO — Godot 4.x 3D Open-World &amp; Life Sim
            </h1>
            <p className="text-xs text-slate-400">
              {paths.length} project files in workspace root (res://)
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={handleDownloadZip}
          disabled={downloading}
          className="flex items-center gap-2 rounded-md bg-sky-500 px-3.5 py-2 text-xs font-medium text-slate-950 transition hover:bg-sky-400 disabled:opacity-60"
        >
          <Download className="h-4 w-4" />
          {downloading ? 'Packaging ZIP...' : 'Download Project (.zip)'}
        </button>
      </header>

      <div className="flex min-h-0 flex-1">
        <aside className="w-80 shrink-0 overflow-y-auto border-r border-slate-800 bg-slate-900/50 p-3">
          <ul className="space-y-1">
            {paths.map((filePath) => {
              const active = filePath === selectedPath;
              return (
                <li key={filePath}>
                  <button
                    type="button"
                    onClick={() => setSelectedPath(filePath)}
                    className={`flex w-full items-center gap-2 rounded px-2.5 py-1.5 text-left text-xs font-mono transition ${
                      active
                        ? 'bg-sky-500/20 text-sky-300'
                        : 'text-slate-300 hover:bg-slate-800/70'
                    }`}
                  >
                    <FileCode2 className="h-3.5 w-3.5 shrink-0 opacity-75" />
                    <span className="truncate">res://{filePath.replace(/^\//, '')}</span>
                  </button>
                </li>
              );
            })}
          </ul>
        </aside>

        <main className="flex min-w-0 flex-1 flex-col">
          <div className="flex items-center justify-between border-b border-slate-800 bg-slate-900/30 px-4 py-2">
            <span className="font-mono text-xs text-slate-300">
              res://{selectedPath.replace(/^\//, '')}
            </span>
            <button
              type="button"
              onClick={handleCopy}
              className="flex items-center gap-1.5 rounded border border-slate-700 bg-slate-800 px-2.5 py-1 text-xs text-slate-200 hover:bg-slate-700"
            >
              {copied ? <Check className="h-3.5 w-3.5 text-emerald-400" /> : <Copy className="h-3.5 w-3.5" />}
              {copied ? 'Copied' : 'Copy'}
            </button>
          </div>
          <pre className="min-h-0 flex-1 overflow-auto p-4 font-mono text-xs leading-relaxed text-slate-200">
            <code>{selectedContent}</code>
          </pre>
        </main>
      </div>
    </div>
  );
}
