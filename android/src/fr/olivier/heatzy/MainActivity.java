package fr.olivier.heatzy;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayInputStream;
import java.io.IOException;

/** Affiche le tableau de bord embarque, servi sous une origine https locale. */
public class MainActivity extends Activity {
  private static final String HOST = "heatzy.local";
  private WebView web;

  @Override
  protected void onCreate(Bundle state) {
    super.onCreate(state);
    web = new WebView(this);
    WebSettings s = web.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setDatabaseEnabled(true);
    web.setWebChromeClient(new WebChromeClient()); // alert, confirm, prompt
    web.setWebViewClient(new WebViewClient() {
      @Override
      public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
        String host = r.getUrl().getHost();
        String file = r.getUrl().getLastPathSegment();
        if (HOST.equals(host)) {
          if ("index.html".equals(file)) return asset("index.html", "text/html");
          return new WebResourceResponse("text/plain", "utf-8", new ByteArrayInputStream(new byte[0]));
        }
        if ("cdnjs.cloudflare.com".equals(host) && "chart.umd.js".equals(file)) {
          return asset("chart.umd.js", "application/javascript");
        }
        return null;
      }

      @Override
      public void onPageFinished(WebView v, String url) {
        // Export et import de fichiers ne sont pas pris en charge dans cette version
        v.evaluateJavascript("document.querySelectorAll('[onclick=\"downloadLog()\"],[onclick=\"openFilePicker()\"]')"
            + ".forEach(function(b){b.style.display='none'})", null);
      }
    });
    setContentView(web);
    web.loadUrl("https://" + HOST + "/index.html");
  }

  private WebResourceResponse asset(String name, String mime) {
    try {
      return new WebResourceResponse(mime, "utf-8", getAssets().open(name));
    } catch (IOException e) {
      return null;
    }
  }

  @Override
  public void onBackPressed() {
    web.evaluateJavascript("(function(){"
        + "if(document.getElementById('room').classList.contains('open')){closeRoom();return true}"
        + "if(document.getElementById('modal-backdrop').classList.contains('open')){closeModalDirect();return true}"
        + "return false})()", new ValueCallback<String>() {
      @Override
      public void onReceiveValue(String handled) {
        if (!"true".equals(handled)) finish();
      }
    });
  }
}
