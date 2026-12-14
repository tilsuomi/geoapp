// Flutter's SVG compiler (vector_graphics) ignores <style> blocks, so shapes
// coloured through CSS classes draw black (California, Zimbabwe...). This
// copies simple `.class{prop:value}` rules onto each element as presentation
// attributes and drops the <style>. Other selectors are not used by any flag;
// they make it throw so a new one is noticed.
import { readFileSync, writeFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

export function inlineSvgStyles(svg) {
  const rules = new Map(); // class -> [[prop, value]]
  const css = [...svg.matchAll(/<style[^>]*>([\s\S]*?)<\/style>/g)].map((m) => m[1]).join('\n');
  if (!css) return svg;
  const body = css.replace(/<!\[CDATA\[|\]\]>/g, '').replace(/\/\*[\s\S]*?\*\//g, '');
  for (const [, selectors, decls] of body.matchAll(/([^{}]+)\{([^}]*)\}/g)) {
    const pairs = decls.split(';').map((d) => d.split(':').map((x) => x.trim())).filter(([p, v]) => p && v);
    for (const sel of selectors.split(',').map((s) => s.trim())) {
      if (!/^\.[\w-]+$/.test(sel)) throw new Error(`unsupported CSS selector in flag: ${sel}`);
      rules.set(sel.slice(1), [...(rules.get(sel.slice(1)) ?? []), ...pairs]);
    }
  }
  return svg
    .replace(/<style[^>]*>[\s\S]*?<\/style>/g, '')
    .replace(/<([a-zA-Z]+)(\s[^>]*?)?(\/?)>/g, (tag, name, attrs = '', close) => {
      const cls = attrs.match(/\sclass="([^"]*)"/);
      if (!cls) return tag;
      let rest = attrs.replace(cls[0], '');
      for (const c of cls[1].split(/\s+/)) {
        for (const [prop, value] of rules.get(c) ?? []) {
          const v = value.replace(/px$/, '');
          // CSS outranks presentation attributes, so replace any already there.
          const re = new RegExp(`\\s${prop}="[^"]*"`);
          rest = re.test(rest) ? rest.replace(re, ` ${prop}="${v}"`) : `${rest} ${prop}="${v}"`;
        }
      }
      return `<${name}${rest}${close}>`;
    });
}

/// Rewrites every .svg in [dir] in place.
export function inlineStylesIn(dir) {
  for (const f of readdirSync(dir).filter((f) => f.endsWith('.svg'))) {
    const path = join(dir, f);
    const before = readFileSync(path, 'utf8');
    const after = inlineSvgStyles(before);
    if (after !== before) writeFileSync(path, after);
  }
}

if (process.argv[1] && import.meta.url === `file://${process.argv[1]}`) {
  for (const dir of process.argv.slice(2)) inlineStylesIn(dir);
}
