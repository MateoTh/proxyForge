{{flutter_js}}
{{flutter_build_config}}

// FT-089 : chargement standard de Flutter, plus l'écran de chargement de
// index.html (#pf-boot). Il part au premier rendu (`flutter-first-frame`,
// émis une fois par le moteur), pas au retour de runApp() : celui-ci rend la
// main dès le premier `await` de main(), avant la première image.
(function () {
  var boot = document.getElementById('pf-boot');

  window.addEventListener('flutter-first-frame', function () {
    if (boot) boot.remove();
  }, { once: true });

  function failed(error) {
    if (boot) {
      boot.classList.add('pf-failed');
      var msg = boot.querySelector('.pf-msg');
      if (msg) {
        msg.textContent = "proxyforge n'a pas pu démarrer dans ce navigateur. Rechargez la page, ou essayez un navigateur à jour.";
      }
    }
    console.error(error);
  }

  var config = {};
  _flutter.loader.load({
    config: config,
    serviceWorkerSettings: {
      serviceWorkerVersion: {{flutter_service_worker_version}}
    },
    onEntrypointLoaded: async function (engineInitializer) {
      try {
        var appRunner = await engineInitializer.initializeEngine(config);
        await appRunner.runApp();
      } catch (error) {
        failed(error);
      }
    }
  }).catch(failed);
})();
