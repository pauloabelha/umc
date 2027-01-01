import './component-figure.css';

export function componentFigure(component, record) {
  return component.render(undefined, {record});
}
