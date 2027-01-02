// Reading edition embeds the existing component renderer, never a separate simulator.
if (window.parent !== window && new URLSearchParams(location.search).get('embed') === '1') {
  document.documentElement.classList.add('book-embed');
  const send = () => window.parent.postMessage({
    type: 'umc-booklet-height',
    height: Math.ceil(document.body.getBoundingClientRect().height),
  }, location.origin);
  const observer = new ResizeObserver(send);
  observer.observe(document.body);
  addEventListener('load', send);
}
