const galleryMode = new URLSearchParams(location.search).get('gallery');
if (galleryMode === 'embedded' || galleryMode === 'classic') {
  const bootstrap = document.createElement('script');
  bootstrap.src = 'flutter_bootstrap.js';
  document.body.append(bootstrap);
} else {
  document.body.append(document.querySelector('#preview').content);
  const stage = document.querySelector('main');
  const device = document.querySelector('#device');
  const buttons = document.querySelectorAll('nav button');

  // Scale the finished browser surface, leaving Flutter's canvas at device size.
  const fit = () => {
    const scale = Math.min(1, stage.clientWidth / device.offsetWidth,
      stage.clientHeight / device.offsetHeight);
    device.style.transform = 'scale(' + scale + ')';
  };
  const observer = new ResizeObserver(fit);
  observer.observe(stage);
  observer.observe(device);
  for (const button of buttons) {
    button.onclick = () => {
      device.dataset.device = button.dataset.device;
      for (const item of buttons) item.setAttribute('aria-pressed', item === button);
      fit();
    };
  }
}
