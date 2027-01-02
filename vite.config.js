import {defineConfig} from 'vite';
import {fileURLToPath} from 'node:url';
import {readFileSync} from 'node:fs';

// Stable URLs for the reading shelf. Emit the authoritative files verbatim.
export const library = {
  'Universal-Marble-Computer-Fixed-Wiring.pdf':
    'research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf',
  'FUN.pdf': 'prior-art/marble-rush-fun-edition/FUN.pdf',
  'FUN-Student.pdf': 'prior-art/marble-rush-student-expanded-edition/STUDENT.pdf',
  'Stack.pdf': 'research/vtech/papers/umc-series/technical/UMC-Technical-Report-The-Verified-Stack.pdf',
  'Stack-Student.pdf': 'research/vtech/papers/stack-student/vol-01/UMC-Stack-Student-Vol-01.pdf',
};
const shelf = {
  name: 'booklet-pdfs',
  generateBundle() {
    for (const [file, path] of Object.entries(library))
      this.emitFile({type: 'asset', fileName: 'book/' + file, source: readFileSync(path)});
  },
  configureServer(server) {
    server.middlewares.use('/book', (req, res, next) => {
      const name = req.url.slice(1).split('?')[0];
      if (!Object.hasOwn(library, name)) return next();
      res.setHeader('Content-Type', 'application/pdf');
      res.end(readFileSync(library[name]));
    });
  },
};
export default defineConfig({
  plugins: [shelf],
  worker: {format: 'es'},
  resolve: {
    alias: {
      'node:assert/strict': fileURLToPath(
        new URL('./research/vtech/lab/booklet/browser-assert.mjs', import.meta.url),
      ),
    },
  },
  build: {
    rollupOptions: {
      input: {
        home: 'index.html',
        virtualBook: 'book/index.html',
        fixture: 'book/fixture.html',
        simulator: 'simulator/index.html',
        machine: 'simulator/machine.html',
        logic: 'simulator/logic.html',
        vtechLab: 'research/vtech/lab/index.html',
        m56: 'research/vtech/lab/m56/index.html',
        vtechCircuits: 'research/vtech/lab/circuits.html',
        booklet: 'research/vtech/lab/booklet/index.html',
        decjzStory: 'research/vtech/papers/umc-course/DECJZ.html',
        vtechGame: 'research/vtech/lab/tic-tac-toe.html',
        vtechCPU: 'research/vtech/lab/bit-cpu.html',
        marblec: 'research/vtech/lab/marblec.html',
        gameWorkbench: 'research/vtech/lab/game-workbench.html',
        crystal: 'research/vtech/lab/crystal.html',
        adder3: 'research/vtech/lab/adder3.html',
        collectorAdder: 'research/vtech/lab/collector-adder.html',
        collectorAdder2: 'research/vtech/lab/collector-adder2.html',
      },
    },
  },
});
