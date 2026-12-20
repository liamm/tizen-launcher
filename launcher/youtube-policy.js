(function (root) {
  'use strict';
  function restricted(date) {
    var minutes = date.getHours() * 60 + date.getMinutes();
    return minutes >= 19 * 60 || minutes < 8 * 60 + 30;
  }
  function create() {
    var count = 0, last = 0, held = false, unlocked = false, launched = false;
    return {
      blocked: function (date) { return restricted(date) && !unlocked; },
      resetSequence: function () { count = 0; last = 0; },
      release: function () { held = false; },
      down: function (now, repeat) {
        if (held || repeat) return;
        held = true;
        count = now - last <= 1500 ? count + 1 : 1;
        last = now;
        if (count === 3) { unlocked = true; count = 0; }
      },
      launch: function () { launched = true; return unlocked; },
      returned: function () {
        if (launched) { unlocked = false; launched = false; }
        count = 0; held = false;
      },
      cancel: function () { unlocked = false; launched = false; count = 0; held = false; }
    };
  }
  var api = {restricted: restricted, create: create};
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.DockYouTubePolicy = api;
})(this);
