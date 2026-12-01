import { execFile } from "node:child_process";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { isAbsolute, join, relative, resolve, sep } from "node:path";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";
import { createTypstImages } from "./typst-images.mjs";

const exec = promisify(execFile);
const compileLimit = 4;

export function typstHtml(root) {
  let images;
  return {
    name: "blog-typst",
    hooks: {
      "astro:config:setup": ({ config, updateConfig }) => {
        images = createTypstImages(config.base);
        updateConfig({ vite: { plugins: [typstPlugin(root, images)] } });
      },
      "astro:build:done": ({ dir }) => images.publish(fileURLToPath(dir)),
    },
  };
}

function typstPlugin(root, images) {
  const dependencies = new Map();
  const queue = [];
  let active = 0;
  let versionCheck;
  const isInsideProject = (file) => {
    const path = relative(root, file);
    return !isAbsolute(path) && path !== ".." && !path.startsWith(`..${sep}`);
  };

  async function compile(file, watch) {
    versionCheck ??= (async () => {
      const { stdout } = await exec("typst", ["--version"], { cwd: root });
      const [, major, minor] = /\btypst (\d+)\.(\d+)/.exec(stdout) ?? [];
      if (!major || (Number(major) === 0 && Number(minor) < 15)) {
        throw new Error(`需要 Typst CLI 0.15 或更新版本才能导出 MathML，当前版本：${stdout.trim()}`);
      }
    })().catch((error) => {
      if (error.code === "ENOENT") throw new Error("未找到 Typst CLI，请安装 Typst 0.15 或更新版本，并加入 PATH。");
      throw error;
    });
    await versionCheck;

    const dir = await mkdtemp(join(tmpdir(), "blog-typst-"));
    try {
      const output = join(dir, "doc.html");
      const deps = join(dir, "deps.json");
      await exec("typst", ["compile", "--root", root, "--features", "html", "--format", "html", "--jobs", "1", "--deps", deps, file, output], {
        cwd: root, windowsHide: true, maxBuffer: 4 * 1024 * 1024,
      });
      const inputs = new Set();
      for (const input of JSON.parse(await readFile(deps, "utf8")).inputs) {
        const dependency = resolve(root, input.replace(/^\\\\\?\\/, ""));
        if (!isInsideProject(dependency)) continue;
        watch(dependency);
        inputs.add(dependency);
      }
      dependencies.set(file, inputs);

      // Keep the complete document, including Typst's generated MathML styles.
      return images.extract(await readFile(output, "utf8"));
    } finally {
      await rm(dir, { recursive: true, force: true });
    }
  }

  return {
    name: "blog-typst-html",
    enforce: "pre",
    configureServer: images.serve,
    async load(id) {
      if (!id.endsWith(".typ")) return;
      const file = resolve(id);
      if (!isInsideProject(file)) return;
      if (active >= compileLimit) await new Promise((ready) => queue.push(ready));
      else active++;
      try {
        const html = await compile(file, (input) => this.addWatchFile(input));
        return `export default ${JSON.stringify(html)};`;
      } catch (error) {
        this.error(error.stderr?.trim() || error.message);
      } finally {
        const next = queue.shift();
        if (next) next();
        else active--;
      }
    },
    handleHotUpdate({ file, modules, server }) {
      const updated = new Set(modules);
      for (const [entry, inputs] of dependencies) {
        if (!inputs.has(resolve(file))) continue;
        for (const mod of server.moduleGraph.getModulesByFile(entry.replaceAll(sep, "/")) ?? []) updated.add(mod);
      }
      return [...updated];
    },
  };
}
