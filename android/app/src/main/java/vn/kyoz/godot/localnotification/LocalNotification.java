package vn.kyoz.godot.localnotification;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

public class LocalNotification extends GodotPlugin {
    private static final String TAG = "GodotLocalNotification";
    private static final int REQUEST_CODE = 6969;

    public LocalNotification(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "LocalNotification";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();

        signals.add(new SignalInfo("error", String.class));
        signals.add(new SignalInfo("permission_request_completed"));

        return signals;
    }

    @Override
    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onMainRequestPermissionsResult(requestCode, permissions, grantResults);

        // "permissions" is empty when the request was interrupted. Always emit the
        // signal, or the game will wait for it forever.
        if (requestCode == REQUEST_CODE) {
            emitSignal("permission_request_completed");
        }
    }

    @UsedByGodot
    public boolean isPermissionGranted() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true;
        }

        Activity activity = getActivity();
        return activity != null && ContextCompat.checkSelfPermission(activity,
                Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED;
    }

    @UsedByGodot
    public void requestPermission() {
        Log.d(TAG, "requestPermission()");

        final Activity activity = getActivity();

        if (activity == null || isPermissionGranted()) {
            emitSignal("permission_request_completed");
            return;
        }

        activity.runOnUiThread(() -> ActivityCompat.requestPermissions(activity,
                new String[]{Manifest.permission.POST_NOTIFICATIONS}, REQUEST_CODE));
    }

    @UsedByGodot
    public void openAppSetting() {
        Log.d(TAG, "openAppSetting()");

        Activity activity = getActivity();
        if (activity == null) {
            return;
        }

        try {
            Intent intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS);
            intent.setData(Uri.fromParts("package", activity.getPackageName(), null));
            activity.startActivity(intent);
        } catch (RuntimeException e) {
            Log.e(TAG, "Can not open app settings", e);
        }
    }

    @UsedByGodot
    public void show(String title, String message, int interval, int tag) {
        Log.d(TAG, "show(" + title + "," + message + "," + interval + "," + tag + ")");

        schedule(title, message, interval, 0, tag);
    }

    @UsedByGodot
    public void showRepeating(String title, String message, int interval, int repeat_interval, int tag) {
        Log.d(TAG, "showRepeating(" + title + "," + message + "," + interval + "," + repeat_interval + "," + tag + ")");

        if (repeat_interval <= 0) {
            Log.w(TAG, "repeat_interval must be greater than 0");
            return;
        }

        schedule(title, message, interval, repeat_interval, tag);
    }

    @UsedByGodot
    public void cancel(int tag) {
        Log.d(TAG, "cancel(" + tag + ")");

        Activity activity = getActivity();
        if (activity == null) {
            return;
        }

        try {
            AlarmManager manager = (AlarmManager) activity.getSystemService(Context.ALARM_SERVICE);
            manager.cancel(getPendingIntent(activity, "", "", tag));
        } catch (RuntimeException e) {
            Log.e(TAG, "Can not cancel the notification", e);
        }
    }

    // Send only one time when repeatInterval is 0
    private void schedule(String title, String message, int interval, int repeatInterval, int tag) {
        if (interval <= 0) {
            Log.w(TAG, "interval must be greater than 0");
            return;
        }

        Activity activity = getActivity();
        if (activity == null) {
            return;
        }

        // Android throws an exception in some cases, like when the app has too many alarms (500)
        try {
            AlarmManager manager = (AlarmManager) activity.getSystemService(Context.ALARM_SERVICE);
            PendingIntent sender = getPendingIntent(activity, title, message, tag);
            long triggerAt = System.currentTimeMillis() + interval * 1000L;

            if (repeatInterval > 0) {
                manager.setRepeating(AlarmManager.RTC_WAKEUP, triggerAt, repeatInterval * 1000L, sender);
            } else {
                manager.set(AlarmManager.RTC_WAKEUP, triggerAt, sender);
            }
        } catch (RuntimeException e) {
            Log.e(TAG, "Can not schedule the notification", e);
        }
    }

    private static PendingIntent getPendingIntent(Context context, String title, String message, int tag) {
        Intent intent = new Intent(context.getApplicationContext(), LocalNotificationReceiver.class);
        intent.putExtra("title", title);
        intent.putExtra("message", message);
        intent.putExtra("notification_id", tag);

        return PendingIntent.getBroadcast(context, tag, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }
}
