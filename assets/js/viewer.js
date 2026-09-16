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

  var stage = document.getElementById('stage');
  if (stage) stepper(stage);
})();
