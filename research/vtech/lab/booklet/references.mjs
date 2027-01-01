import chapters from './chapters.json' with {type: 'json'};
import {edition, programFiles} from './library/editions.mjs';

export const git = 'https://github.com/pauloabelha/umc/blob/main/';

export function references(id, run, option, spec = edition(id, option)) {
  const page = chapters[id]?.at(spec?.pageIndex ?? 0);
  const links = [];
  const add = ([label, path]) => links.push({
    label, href: path.startsWith('https://') ? path : git + path, chapter: false,
  });
  spec?.links?.forEach(add);
  if (page) links.push({
    label: 'PDF · ' + page, href: '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + page,
    chapter: true,
  });
  const files = spec?.files ?? (run?.m ? programFiles(id) : []);
  files.forEach(add);
  return links;
}
