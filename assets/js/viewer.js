/* Framed-print viewer: the homepage stepper and the gallery lightbox.
   No autoplay — the photograph moves only when the visitor asks. */
(function () {
  'use strict';

  function stepper(root) {
    var slides = root.querySelectorAll('[data-slide]');
    if (!slides.length) return;
    var i = 0;

    function show(n) {
      i = (n + slides.length) % slides.length;
      for (var k = 0; k < slides.length; k++) {
        slides[k].classList.toggle('on', k === i);
      }
    }

    root.querySelectorAll('[data-step]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        show(i + parseInt(btn.getAttribute('data-step'), 10));
      });
    });

    document.addEventListener('keydown', function (e) {
      if (document.querySelector('.lightbox.on')) return;
      if (e.key === 'ArrowLeft') show(i - 1);
      if (e.key === 'ArrowRight') show(i + 1);
    });
  }

  function lightbox() {
    var grid = document.getElementById('grid');
    var box = document.getElementById('lightbox');
    if (!grid || !box) return;

    var tiles = [].slice.call(grid.querySelectorAll('.tile'));
    if (!tiles.length) return;
    var img = document.getElementById('lb-img');
    var cap = document.getElementById('lb-cap');
    var num = document.getElementById('lb-num');
    var i = 0;
    var opener = null;

    function pad(n) { return (n < 10 ? '0' : '') + n; }

    function paint() {
      var t = tiles[i];
      img.src = t.getAttribute('data-full');
      img.alt = t.getAttribute('data-caption') || '';
      cap.textContent = t.getAttribute('data-caption') || '';
      num.textContent = pad(i + 1) + ' / ' + pad(tiles.length);
    }
    function open(n) { opener = tiles[n]; i = n; paint(); box.classList.add('on'); box.focus(); }
    function close() { box.classList.remove('on'); if (opener) { opener.focus(); opener = null; } }
    function move(d) { i = (i + d + tiles.length) % tiles.length; paint(); }

    tiles.forEach(function (t, n) {
      t.addEventListener('click', function (e) { e.preventDefault(); open(n); });
    });
    box.querySelectorAll('[data-lb]').forEach(function (b) {
      b.addEventListener('click', function () {
        move(parseInt(b.getAttribute('data-lb'), 10));
      });
    });
    box.querySelector('.lb-close').addEventListener('click', close);
    box.addEventListener('click', function (e) { if (e.target === box) close(); });

    document.addEventListener('keydown', function (e) {
      if (!box.classList.contains('on')) return;
      if (e.key === 'Escape') close();
      if (e.key === 'ArrowLeft') move(-1);
      if (e.key === 'ArrowRight') move(1);
    });
  }

  var stage = document.getElementById('stage');
  if (stage) stepper(stage);
  lightbox();
})();
