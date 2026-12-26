// Shown until Flutter has drawn the app. The page allows no scripts of its own
// inside index.html, so this is a file.
const slow = setTimeout(() => {
  document.getElementById('slow').hidden = false;
}, 20000);

addEventListener('flutter-first-frame', () => {
  clearTimeout(slow);
  document.getElementById('splash').remove();
}, { once: true });
