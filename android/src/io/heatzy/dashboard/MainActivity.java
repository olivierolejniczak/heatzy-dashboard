package io.heatzy.dashboard;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/** Viewer only: shows the dashboard served by the collector host (URL baked in assets/url.txt at build time). */
public class MainActivity extends Activity {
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
      public void onPageFinished(WebView v, String url) {
        // Export/import need a file picker and downloads, unsupported in WebView here
        v.evaluateJavascript("document.querySelectorAll('[onclick=\"downloadLog()\"],[onclick=\"openFilePicker()\"]')"
            + ".forEach(function(b){b.style.display='none'})", null);
      }
    });
    setContentView(web);
    try (BufferedReader r = new BufferedReader(new InputStreamReader(getAssets().open("url.txt")))) {
      web.loadUrl(r.readLine().trim());
    } catch (Exception e) {
      throw new RuntimeException(e);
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
