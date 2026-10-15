package org.latarnik.tap;

import android.content.Context;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;

public final class TapBridge implements SensorEventListener {
    private static TapBridge current;

    private final SensorManager manager;

    private TapBridge(SensorManager manager) {
        this.manager = manager;
    }

    public static boolean start(Context context) {
        if (current != null) {
            return true;
        }
        SensorManager manager = (SensorManager) context.getSystemService(Context.SENSOR_SERVICE);
        if (manager == null) {
            return false;
        }
        Sensor sensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
        if (sensor == null) {
            return false;
        }
        TapBridge bridge = new TapBridge(manager);
        if (!manager.registerListener(bridge, sensor, SensorManager.SENSOR_DELAY_FASTEST)) {
            return false;
        }
        current = bridge;
        return true;
    }

    public static void stop() {
        if (current == null) {
            return;
        }
        current.manager.unregisterListener(current);
        current = null;
    }

    @Override
    public void onSensorChanged(SensorEvent event) {
        onSample(event.timestamp, event.values[0], event.values[1], event.values[2]);
    }

    @Override
    public void onAccuracyChanged(Sensor sensor, int accuracy) {
    }

    private static native void onSample(long timestampNs, float x, float y, float z);
}
