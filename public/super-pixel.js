(function () {
  "use strict";

  var script = document.currentScript || document.querySelector("script[data-pixel-id]");
  var config = {
    pixelId: script && script.getAttribute("data-pixel-id"),
    endpoint: script && script.getAttribute("data-endpoint")
  };

  var listeners = [];

  function emit(event) {
    listeners.forEach(function (listener) {
      try {
        listener(event);
      } catch (error) {
        return;
      }
    });
  }

  function sessionId() {
    if (window.crypto && crypto.randomUUID) return "sess_" + crypto.randomUUID();
    return "sess_" + Date.now().toString(36) + Math.random().toString(36).slice(2);
  }

  var session = {
    session_id: sessionId(),
    pixel_id: config.pixelId,
    page_url: location.href,
    referrer: document.referrer || null,
    started_at: new Date().toISOString()
  };

  function post(path, body) {
    if (!config.endpoint) return Promise.resolve(null);
    return fetch(config.endpoint.replace(/\/$/, "") + path, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
      keepalive: true
    })
      .then(function (response) {
        return response.json().then(function (body) {
          return response.ok ? body : { error: body };
        });
      })
      .catch(function () {
        return null;
      });
  }

  function subscribe(leadToken) {
    if (!config.endpoint || !window.EventSource) return;

    var source = new EventSource(
      config.endpoint.replace(/\/$/, "") + "/leads/" + leadToken + "/activity?pixel_id=" +
      encodeURIComponent(config.pixelId)
    );

    source.addEventListener("layer_result", function (message) {
      var data = JSON.parse(message.data);
      emit({ type: "layer_result", layer: data.layer, verdict: data.verdict, detail: data.detail });
    });

    source.addEventListener("final_verdict", function (message) {
      var data = JSON.parse(message.data);
      emit({ type: "final_verdict", verdict: data.verdict, score: data.score, reasons: data.reasons });
      source.close();
    });

    source.addEventListener("activity", function (message) {
      var data = JSON.parse(message.data);
      emit({ type: "info", message: data.message });
    });
  }

  function track(form) {
    var fields = form.querySelectorAll("input, select, textarea");

    Array.prototype.forEach.call(fields, function (field) {
      ["focus", "blur", "change"].forEach(function (type) {
        field.addEventListener(type, function () {
          emit({
            type: "field",
            interaction: { name: field.name || field.id || "field", action: type }
          });
        });
      });
    });

    form.addEventListener("submit", function (event) {
      if (form.hasAttribute("data-pixel-demo")) event.preventDefault();

      var values = {};
      Array.prototype.forEach.call(fields, function (field) {
        if (field.name) values[field.name] = field.value;
      });

      var payload = {
        session_id: session.session_id,
        pixel_id: config.pixelId,
        submitted_at: new Date().toISOString(),
        form_dwell_ms: Date.now() - new Date(session.started_at).getTime(),
        fields: values
      };

      emit({ type: "submitted", lead: payload });

      post("/leads", payload).then(function (response) {
        if (response && response.lead_token) {
          subscribe(response.lead_token);
        } else if (response && response.error) {
          emit({ type: "info", message: "Lead could not be submitted." });
        }
      });
    });
  }

  window.SuperPixel = {
    config: config,
    session: session,
    onActivity: function (listener) {
      listeners.push(listener);
    },
    attach: track
  };

  function boot() {
    Array.prototype.forEach.call(document.querySelectorAll("form[data-pixel-form]"), track);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }

  post("/visit", {
    session_id: session.session_id,
    pixel_id: config.pixelId,
    page_url: session.page_url,
    referrer: session.referrer,
    started_at: session.started_at
  });

  emit({ type: "session_started", session: session });
})();
