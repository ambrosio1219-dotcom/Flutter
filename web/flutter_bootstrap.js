{{flutter_js}}
{{flutter_build_config}}

// 로딩 화면의 진행 막대. 내려받는 동안은 다음 단계 쪽으로 천천히 다가가고,
// 단계가 끝날 때마다 앞으로 넘어간다. 게임 첫 화면이 그려지면 로딩 화면을 걷는다.
(function () {
  var fill = document.getElementById('boot-fill');
  var msg = document.getElementById('boot-msg');
  var glow = document.getElementById('boot-glow');
  var now = 4, target = 45;
  function show() { if (fill) fill.style.width = now.toFixed(0) + '%'; }
  var creep = setInterval(function () { now += (target - now) * 0.06; show(); }, 120);
  function step(p, next, text) {
    now = Math.max(now, p); target = next; show();
    if (text && msg) msg.textContent = text;
  }
  function done() {
    clearInterval(creep);
    now = 100; show();
    if (glow) glow.style.opacity = '.55';
    if (msg) msg.textContent = '방 불을 켰어요';
    setTimeout(function () {
      var boot = document.getElementById('boot');
      if (!boot) return;
      boot.classList.add('gone');
      setTimeout(function () { boot.remove(); }, 500);
    }, 380);
  }
  _flutter.loader.load({
    onEntrypointLoaded: async function (engineInitializer) {
      step(50, 80, '책상을 닦는 중');
      var appRunner = await engineInitializer.initializeEngine();
      step(80, 96, '방 불을 켜는 중');
      await appRunner.runApp();
      // 첫 화면이 실제로 그려질 때까지 두 프레임 기다린다.
      requestAnimationFrame(function () { requestAnimationFrame(done); });
    },
  });
})();
