// Node only. Prepare the immutable model once per lane, never once per candidate.
// Each lane runs one chunk at a time, even when the evaluator is asynchronous.
import {Worker} from 'node:worker_threads';

export async function prepareChunk(url, config) {
  const {prepare} = await import(url);
  if (typeof prepare !== 'function') throw TypeError('Model must export prepare(config)');
  const evaluate = await prepare(config);
  if (typeof evaluate !== 'function') throw TypeError('prepare must return a candidate evaluator');
  return async (chunk) => {
    const outputs = [];
    for (const candidate of chunk) {
      const value = evaluate(candidate);
      outputs.push(typeof value?.then === 'function' ? await value : value);
    }
    return outputs;
  };
}

function spawn(url, config) {
  const worker = new Worker(new URL('./worker.js', import.meta.url), {
    workerData: {url, config},
    execArgv: [],
  });
  let pending, failure;
  const receive = () => new Promise((resolve, reject) => {
    pending = {resolve, reject};
  });
  function fail(error) {
    failure ??= error;
    pending?.reject(failure);
    pending = null;
  }
  worker.on('error', fail);
  worker.on('messageerror', fail);
  worker.on('exit', code => fail(Error('Batch worker exited with code ' + code)));
  worker.on('message', ({outputs, error}) => {
    if (!pending) return;
    const task = pending;
    pending = null;
    if (error) task.reject(error);
    else task.resolve(outputs);
  });
  return {
    ready: receive(),
    run(chunk) {
      if (failure) throw failure;
      worker.postMessage(chunk);
      return receive();
    },
    close: () => worker.terminate(),
  };
}

/** Pass a local module URL. Supply independent, structured-cloneable inputs and outputs. */
export async function createBatch(model, {workers = 0, chunkSize = 128, config} = {}) {
  if (!(model instanceof URL) || model.protocol !== 'file:') throw TypeError('Expected a local model URL');
  if (!Number.isSafeInteger(workers) || workers < 0) throw RangeError('Invalid workers');
  if (!Number.isSafeInteger(chunkSize) || chunkSize < 1) throw RangeError('Invalid chunkSize');

  const lanes = [];
  async function stop() {
    await Promise.all(lanes.map(lane => lane.close()));
  }
  if (!workers) {
    lanes.push({run: await prepareChunk(model.href, config), close() {}});
  } else {
    try {
      await Promise.all(Array.from({length: workers}, async () => {
        const lane = spawn(model.href, config);
        lanes.push(lane);
        await lane.ready;
      }));
    } catch (error) {
      await stop();
      throw error;
    }
  }

  async function distribute(items) {
    if (!Array.isArray(items)) throw TypeError('Expected a candidate array');
    const results = new Array(items.length);
    let next = 0, failure;
    // Dynamic scheduling keeps skewed searches balanced. A failed map must drain
    // its outstanding messages before another map can reuse the same lanes.
    await Promise.all(lanes.map(async lane => {
      while (!failure && next < items.length) {
        const start = next;
        next += chunkSize;
        try {
          const values = await lane.run(items.slice(start, next));
          for (let i = 0; i < values.length; i++) results[start + i] = values[i];
        } catch (error) {
          failure ??= new Error('Batch at offset ' + start + ': ' + String(error), {cause: error});
        }
      }
    }));
    if (failure) throw failure;
    return results;
  }

  let tail = Promise.resolve(), closed;
  return {
    map(items) {
      if (closed) return Promise.reject(Error('Batch closed'));
      const result = tail.then(() => distribute(items));
      // Deliver the error to this caller while leaving the next batch runnable.
      tail = result.catch(() => {});
      return result;
    },
    close() { return closed ??= tail.then(stop); },
  };
}
