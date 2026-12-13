package io.heatzy.dashboard;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.text.InputType;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.EditText;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/**
 * Viewer only: shows the dashboard served by the collector host.
 * Address: saved by the user, else the build-time default (assets/url.txt), else asked on first run.
 * Change it later by long-pressing the page title, or when the page fails to load.
 */
public class MainActivity extends Activity {
  private WebView web;
  private SharedPreferences prefs;
  private boolean loaded;

  @Override
  protected void onCreate(Bundle state) {
    super.onCreate(state);
    prefs = getSharedPreferences("heatzy", MODE_PRIVATE);
    web = new WebView(this);
    WebSettings s = web.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setDatabaseEnabled(true);
    web.setWebChromeClient(new WebChromeClient()); // alert, confirm, prompt
    web.addJavascriptInterface(new Object() {
      @JavascriptInterface
      public void changeUrl() {
        runOnUiThread(new Runnable() { public void run() { askUrl(); } });
      }
    }, "HeatzyApp");
    web.setWebViewClient(new WebViewClient() {
      @Override
      public void onPageFinished(WebView v, String url) {
        if (!url.startsWith("about:")) loaded = true;
        // Export/import need a file picker and downloads, unsupported in WebView here.
        // Long press on the title opens the address dialog.
        v.evaluateJavascript("document.querySelectorAll('[onclick=\"downloadLog()\"],[onclick=\"openFilePicker()\"]')"
            + ".forEach(function(b){b.style.display='none'});"
            + "var h=document.querySelector('h1');if(h&&!h._u){h._u=1;var t;h.style.webkitUserSelect='none';h.style.userSelect='none';h.oncontextmenu=function(){return false};"
            + "h.addEventListener('touchstart',function(){t=setTimeout(function(){HeatzyApp.changeUrl()},400)});"
            + "['touchend','touchmove','touchcancel'].forEach(function(e){h.addEventListener(e,function(){clearTimeout(t)})})}", null);
      }

      @Override
      public void onReceivedError(WebView v, WebResourceRequest r, WebResourceError e) {
        if (r.isForMainFrame()) askUrl(); // wrong or unreachable address
      }
    });
    setContentView(web);
    String url = prefs.getString("url", "");
    if (url.isEmpty()) url = defaultUrl();
    if (url.isEmpty()) askUrl(); else load(url);
  }

  /** Load, and offer the address dialog if nothing shows up within 12 s (unreachable host hangs). */
  private void load(String url) {
    loaded = false;
    web.loadUrl(url);
    web.postDelayed(new Runnable() { public void run() { if (!loaded) askUrl(); } }, 12000);
  }

  private String defaultUrl() {
    try (BufferedReader r = new BufferedReader(new InputStreamReader(getAssets().open("url.txt")))) {
      String l = r.readLine();
      return l == null ? "" : l.trim();
    } catch (Exception e) {
      return "";
    }
  }

  private void askUrl() {
    final EditText in = new EditText(this);
    in.setInputType(InputType.TYPE_TEXT_VARIATION_URI);
    in.setHint("http://192.168.1.10:8088/");
    String cur = prefs.getString("url", defaultUrl());
    in.setText(cur.isEmpty() ? "http://" : cur);
    in.selectAll(); // typing replaces the old address
    new AlertDialog.Builder(this)
        .setTitle("Collector address")
        .setView(in)
        .setPositiveButton("OK", new DialogInterface.OnClickListener() {
          public void onClick(DialogInterface d, int w) {
            String u = in.getText().toString().trim();
            if (!u.startsWith("http://") && !u.startsWith("https://")) u = "http://" + u;
            prefs.edit().putString("url", u).apply();
            load(u);
          }
        })
        .setNegativeButton("Cancel", null)
        .show();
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
