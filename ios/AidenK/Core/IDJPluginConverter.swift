import Foundation

/// Converts an i短剧 `.idjplugin` (JSON `{manifest, files}`) into the bundle
/// shape Above's core installs. The original `main.js` is kept verbatim and a
/// small adapter maps its hooks onto Above's plugin contract.
enum IDJPluginConverter {

    enum ConvertError: LocalizedError {
        case message(String)

        var errorDescription: String? {
            switch self {
            case .message(let text): return text
            }
        }
    }

    static func looksLikeIDJ(_ object: [String: Any]) -> Bool {
        object["manifest"] is [String: Any] && object["files"] is [String: Any]
    }

    static func bundleData(from object: [String: Any]) throws -> Data {
        guard let manifest = object["manifest"] as? [String: Any],
              let files = object["files"] as? [String: Any] else {
            throw ConvertError.message("不是 i短剧插件包")
        }
        let rawID = (manifest["id"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let id = rawID.lowercased()
        guard !id.isEmpty else { throw ConvertError.message("i短剧插件缺少 id") }
        let name = (manifest["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? id
        let version = (manifest["version"] as? String) ?? "1.0.0"
        let entry = (manifest["entry"] as? String) ?? "main.js"
        guard let main = files[entry] as? String, !main.isEmpty else {
            throw ConvertError.message("i短剧插件缺少入口脚本 \(entry)")
        }

        let permissions = manifest["permissions"] as? [String: Any]
        let hosts = (permissions?["http"] as? [String]) ?? []
        let loginURL = (manifest["loginUrl"] as? String) ?? ""
        var network: [String: Any] = [:]
        if !loginURL.isEmpty { network["loginUrl"] = loginURL }
        if !hosts.isEmpty { network["allowedHosts"] = hosts }

        var adapted: [String: Any] = [
            "id": id,
            "name": name,
            "label": name,
            "version": version,
            "entry": "plugin.ts",
            "group": "video",
            "accentColor": "#7C5CFF",
            "capabilities": ["home", "detail", "search", "cookie_auth"]
        ]
        if !network.isEmpty { adapted["network"] = network }

        var encoded: [String: String] = [
            "idj.js": Data(main.utf8).base64EncodedString(),
            "shim.js": Data(shimJS.utf8).base64EncodedString(),
            "plugin.ts": Data(adapterTS.utf8).base64EncodedString()
        ]
        // Keep auxiliary assets (if any) so a plugin that reads its own files
        // still works after conversion. The entry is stored as idj.js above.
        for (key, value) in files where key != entry {
            if let text = value as? String {
                encoded[key] = Data(text.utf8).base64EncodedString()
            }
        }

        let bundle: [String: Any] = [
            "id": id,
            "manifestJson": adapted,
            "files": encoded
        ]
        return try JSONSerialization.data(withJSONObject: bundle, options: [])
    }

    private static let shimJS = """
    // i短剧 host shim: the original plugin expects host.http / host.crypto /
    // host.storage / host.codec / host.url. Above exposes a smaller host, so
    // add the missing pieces without touching the original script.
    (function () {
      const h = host;
      if (!h) return;
      if (!h.http) {
        h.http = {
          request: async function (opt) {
            const o = opt || {};
            const method = String(o.method || 'GET').toUpperCase();
            const headers = Object.assign({}, o.headers || {});
            const init = { method: method, headers: headers, redirect: 'follow' };
            if (o.body !== undefined && o.body !== null && method !== 'GET' && method !== 'HEAD') {
              init.body = typeof o.body === 'string' ? o.body : JSON.stringify(o.body);
            }
            let timer = null;
            if (o.timeout && typeof AbortController !== 'undefined') {
              const controller = new AbortController();
              init.signal = controller.signal;
              timer = setTimeout(function () { controller.abort(); }, Number(o.timeout) || 15000);
            }
            try {
              const res = await fetch(o.url, init);
              const text = await res.text();
              let body = text;
              if (o.responseType === 'base64') {
                try { body = btoa(unescape(encodeURIComponent(text))); } catch (e) { body = text; }
              }
              const outHeaders = {};
              try { res.headers.forEach(function (v, k) { outHeaders[k] = v; }); } catch (e) {}
              return { status: res.status, headers: outHeaders, body: body };
            } finally {
              if (timer) clearTimeout(timer);
            }
          }
        };
      }
      if (!h.crypto) h.crypto = {};
      if (!h.crypto.hmac) {
        h.crypto.hmac = function (_alg, key, message, _format) {
          return h.hmacSHA256Hex(String(key), String(message));
        };
      }
      if (!h.crypto.randomHex) {
        h.crypto.randomHex = function (n) { return h.randomHex(Number(n) || 16); };
      }
      if (!h.storage) {
        h.storage = {
          get: function (k) { return h.kvGet(String(k)); },
          set: function (k, v) { h.kvSet(String(k), v === null || v === undefined ? null : String(v)); }
        };
      }
      if (!h.codec) h.codec = {};
      if (!h.codec.gunzip) {
        h.codec.gunzip = function (value) {
          const s = String(value || '');
          try { return decodeURIComponent(escape(atob(s))); } catch (e) { return s; }
        };
      }
      if (!h.url) h.url = {};
      if (!h.url.resolve) {
        h.url.resolve = function (base, rel) {
          try { return new URL(String(rel), String(base)).toString(); } catch (e) { return String(rel); }
        };
      }
      if (!h.log) h.log = function () { try { console.log.apply(console, arguments); } catch (e) {} };
      if (!h.error) h.error = function (code, message) { return new Error(message || code || 'plugin error'); };
    })();
    """

    private static let adapterTS = """
    import "./shim.js";
    import idj from "./idj.js";

    function card(x) {
      const c = x || {};
      const id = String(c.id || c.variant_id || "");
      const title = String(c.title || "");
      if (!id || !title) return null;
      const out = { id: id, title: title };
      const cover = c.cover || c.poster_url || c.cover_url || c.backdrop_url || c.carousel_url;
      if (cover) out.poster_url = String(cover);
      if (c.remarks) out.remarks = String(c.remarks);
      if (c.desc) out.description = String(c.desc);
      return out;
    }

    function cards(list) {
      const out = [];
      const raw = Array.isArray(list) ? list : [];
      for (let i = 0; i < raw.length; i++) {
        const c = card(raw[i]);
        if (c) out.push(c);
      }
      return out;
    }

    function categoryID(q) {
      const a = q || {};
      if (a.kind && a.kind !== "home") return String(a.kind);
      if (a.filters && a.filters.id) return String(a.filters.id);
      if (a.filters && a.filters.channel) return String(a.filters.channel);
      return "feed";
    }

    export async function homeFeed(_cursor) {
      const r = await idj.home({});
      const list = cards(r && r.items);
      return {
        sections: list.length ? [{ id: "home", title: "推荐", cards: list }] : [],
        has_more: false
      };
    }

    export async function channels() {
      const r = await idj.home({});
      const raw = Array.isArray(r && r.categories) ? r.categories : [];
      const out = [];
      for (let i = 0; i < raw.length; i++) {
        const c = raw[i] || {};
        const id = String(c.id || "");
        const title = String(c.name || c.title || id);
        if (id && title) out.push({ id: id, title: title, kind: "grid" });
      }
      return out;
    }

    export async function browseCatalog(q) {
      const a = q || {};
      const page = Math.max(1, Number(a.page) || 1);
      let r;
      if (a.query) {
        r = await idj.search({ keyword: String(a.query), page: page });
      } else {
        const filters = [];
        if (a.filters && typeof a.filters === "object") {
          for (const k in a.filters) {
            if (Object.prototype.hasOwnProperty.call(a.filters, k) && a.filters[k]) {
              filters.push(String(a.filters[k]));
            }
          }
        }
        r = await idj.category({ id: categoryID(a), page: page, filters: filters });
      }
      return {
        cards: cards(r && r.items),
        page: page,
        has_more: !!(r && r.hasMore)
      };
    }

    export async function detail(id) {
      const r = await idj.detail({ id: String(id) });
      if (r && r.mode === "list") {
        return {
          card: { id: String(id), title: String(r.title || id), content_kind: "list" },
          description: ""
        };
      }
      const episodes = (r && r.lines && r.lines[0] && r.lines[0].episodes) || [];
      host.kvSet("idj:eps:" + String(id), JSON.stringify(episodes));
      const c = card({ id: id, title: r && r.title, cover: r && r.cover, desc: r && r.desc }) || {
        id: String(id), title: String((r && r.title) || id)
      };
      return {
        card: c,
        description: (r && r.desc) || "",
        total_episode_count: episodes.length
      };
    }

    export async function episodes(id, offset, limit) {
      const key = "idj:eps:" + String(id);
      let raw = host.kvGet(key);
      if (!raw) {
        await detail(id);
        raw = host.kvGet(key);
      }
      let list = [];
      try { list = JSON.parse(raw || "[]"); } catch (e) { list = []; }
      if (!Array.isArray(list)) list = [];
      const start = Math.max(0, Number(offset) || 0);
      const size = Math.max(1, Number(limit) || 40);
      const out = [];
      for (let i = start; i < list.length && out.length < size; i++) {
        const e = list[i] || {};
        const token = String(e.id || e.token || "");
        if (!token) continue;
        out.push({
          id: token,
          number: i + 1,
          title: String(e.name || e.title || ("第 " + (i + 1) + " 集")),
          token: token
        });
      }
      return {
        episodes: out,
        offset: start,
        limit: size,
        total_count: list.length,
        has_more: start + out.length < list.length
      };
    }

    export async function resolvePlayable(token, _providerID) {
      const r = await idj.play({ episodeId: String(token) });
      const streams = Array.isArray(r && r.streams) ? r.streams : [];
      const stream = streams[0];
      if (!stream || !stream.url) throw new Error("没有可播放线路");
      return {
        stream_url: String(stream.url),
        url_kind: String(stream.format || "hls") === "mp4" ? "mp4" : "hls",
        label: String(stream.name || "线路"),
        headers: stream.headers || {},
        episode_token: String(token)
      };
    }

    export async function authStatus() {
      try {
        const p = await idj.accountProfile();
        return {
          signed_in: !!(p && p.loggedIn),
          nickname: String((p && p.nickname) || ""),
          user_id: String((p && p.id) || "")
        };
      } catch (e) {
        return { signed_in: false };
      }
    }

    export async function importCookie(raw) {
      host.importCookie(String(raw || ""));
    }

    export async function logout() {
      try { await idj.accountLogout(); } catch (e) {}
    }
    """
}
