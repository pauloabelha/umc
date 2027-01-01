import {parentPort, workerData} from 'node:worker_threads';
import {prepareChunk} from './batch.js';

const run = await prepareChunk(workerData.url, workerData.config);
parentPort.on('message', async chunk => {
  try {
    parentPort.postMessage({outputs: await run(chunk)});
  } catch (error) {
    parentPort.postMessage({error: new Error(String(error))});
  }
});
parentPort.postMessage({ready: true});
