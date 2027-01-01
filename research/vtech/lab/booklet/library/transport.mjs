import {Component} from '../../../../../src/component.js';

export function describeTransport(part, fallback) {
  return Component.describe(part).presentation?.transport ?? {source: fallback, transition: 'Follow the guide.'};
}
