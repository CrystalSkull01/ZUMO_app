package lk.zumo.mobile

import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android outlines the focused view in a bright colour when the app is
        // used with a keyboard (for example typing into the emulator). Flutter
        // draws the whole app in one view, so that outline ran around the
        // entire screen. Flutter shows its own focus where it matters.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            hideFocusOutline(window.decorView)
        }
    }

    private fun hideFocusOutline(view: View) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            view.defaultFocusHighlightEnabled = false
        }
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) hideFocusOutline(view.getChildAt(i))
        }
    }
}
