# frozen_string_literal: true

module Layers
  class VpnProxy < Base
    private

    def evaluate
      signals = []
      signals << "VPN" if payload["is_vpn"]
      signals << "proxy" if payload["is_proxy"]
      signals << "Tor" if payload["is_tor"]
      signals << "datacenter" if payload["is_datacenter"]
      signals << "visit IP differs from submit IP" unless payload["site_visit_ip_matches_submit_ip"]

      risk = payload["risk"]

      if signals.empty? && (risk.blank? || risk == "low")
        Outcome.passed("No IP risk signals.", payload)
      else
        detail = signals.any? ? signals.join(", ") : "risk #{risk}"
        Outcome.warning("IP signals: #{detail}.", payload)
      end
    end
  end
end
