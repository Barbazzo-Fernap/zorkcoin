// Copyright (c) 2024 Zork Network Node developers
package network.zork.zorkcoin;

import android.app.Service;
import android.content.Intent;
import android.os.IBinder;
import android.os.Binder;
import android.util.Log;
import android.content.Context;
import java.io.File;

public class ZorkcoinDaemonService extends Service {
    private static final String TAG = "ZorkcoinDaemonService";
    
    static {
        System.loadLibrary("zorkcoind_jni");
    }
    
    private final IBinder binder = new LocalBinder();
    private boolean isRunning = false;
    private String dataDir;
    
    public class LocalBinder extends Binder {
        ZorkcoinDaemonService getService() {
            return ZorkcoinDaemonService.this;
        }
    }
    
    @Override
    public IBinder onBind(Intent intent) {
        return binder;
    }
    
    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        Log.d(TAG, "Service onStartCommand called");
        
        if (!isRunning) {
            startDaemon();
        }
        
        // Return START_STICKY so service restarts if killed
        return START_STICKY;
    }
    
    @Override
    public void onCreate() {
        super.onCreate();
        Log.d(TAG, "Service onCreate");
        
        // Set up data directory in app's private files directory
        File filesDir = getApplicationContext().getFilesDir();
        dataDir = new File(filesDir, "zorkcoin_data").getAbsolutePath();
        new File(dataDir).mkdirs();
        Log.d(TAG, "Data directory: " + dataDir);
    }
    
    @Override
    public void onDestroy() {
        super.onDestroy();
        Log.d(TAG, "Service onDestroy");
        stopDaemon();
    }
    
    public boolean startDaemon() {
        if (isRunning) {
            Log.w(TAG, "Daemon already running");
            return false;
        }
        
        Log.i(TAG, "Starting Zorkcoin daemon...");
        int result = startDaemonNative(dataDir, null);
        if (result == 0) {
            isRunning = true;
            Log.i(TAG, "Zorkcoin daemon started successfully");
            return true;
        } else {
            String error = getLastErrorNative();
            Log.e(TAG, "Failed to start daemon: " + error);
            return false;
        }
    }
    
    public boolean stopDaemon() {
        if (!isRunning) {
            Log.w(TAG, "Daemon not running");
            return false;
        }
        
        Log.i(TAG, "Stopping Zorkcoin daemon...");
        int result = stopDaemonNative();
        if (result == 0) {
            isRunning = false;
            Log.i(TAG, "Zorkcoin daemon stopped");
            return true;
        } else {
            Log.e(TAG, "Failed to stop daemon");
            return false;
        }
    }
    
    public boolean isDaemonRunning() {
        return isRunning && isRunningNative();
    }
    
    public String getDataDirectory() {
        return dataDir;
    }
    
    // Native methods
    private native int startDaemonNative(String dataDir, String confFile);
    private native int stopDaemonNative();
    private native boolean isRunningNative();
    private native String getLastErrorNative();
}

