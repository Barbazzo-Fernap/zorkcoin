// Copyright (c) 2024 Zork Network Node developers
package network.zork.zorkcoin;

import android.app.Activity;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.ServiceConnection;
import android.os.Bundle;
import android.os.IBinder;
import android.util.Log;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;
import android.view.View;

public class MainActivity extends Activity {
    private static final String TAG = "MainActivity";
    
    private ZorkcoinDaemonService daemonService;
    private boolean serviceBound = false;
    
    private Button startButton;
    private Button stopButton;
    private TextView statusText;
    private TextView dataDirText;
    
    private ServiceConnection serviceConnection = new ServiceConnection() {
        @Override
        public void onServiceConnected(ComponentName name, IBinder service) {
            ZorkcoinDaemonService.LocalBinder binder = 
                (ZorkcoinDaemonService.LocalBinder) service;
            daemonService = binder.getService();
            serviceBound = true;
            updateUI();
            Log.d(TAG, "Service connected");
        }
        
        @Override
        public void onServiceDisconnected(ComponentName name) {
            serviceBound = false;
            daemonService = null;
            Log.d(TAG, "Service disconnected");
        }
    };
    
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        
        // Find views
        startButton = findViewById(R.id.start_button);
        stopButton = findViewById(R.id.stop_button);
        statusText = findViewById(R.id.status_text);
        dataDirText = findViewById(R.id.data_dir_text);
        
        // Set up button listeners
        startButton.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                if (daemonService != null) {
                    if (daemonService.startDaemon()) {
                        Toast.makeText(MainActivity.this, 
                            "Daemon started", Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(MainActivity.this, 
                            "Failed to start daemon", Toast.LENGTH_LONG).show();
                    }
                    updateUI();
                }
            }
        });
        
        stopButton.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                if (daemonService != null) {
                    if (daemonService.stopDaemon()) {
                        Toast.makeText(MainActivity.this, 
                            "Daemon stopped", Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(MainActivity.this, 
                            "Failed to stop daemon", Toast.LENGTH_LONG).show();
                    }
                    updateUI();
                }
            }
        });
        
        // Bind to service
        Intent intent = new Intent(this, ZorkcoinDaemonService.class);
        bindService(intent, serviceConnection, Context.BIND_AUTO_CREATE);
        startService(intent);
    }
    
    @Override
    protected void onDestroy() {
        super.onDestroy();
        if (serviceBound) {
            unbindService(serviceConnection);
            serviceBound = false;
        }
    }
    
    private void updateUI() {
        if (daemonService != null) {
            boolean running = daemonService.isDaemonRunning();
            statusText.setText(running ? "Running" : "Stopped");
            startButton.setEnabled(!running);
            stopButton.setEnabled(running);
            
            String dataDir = daemonService.getDataDirectory();
            if (dataDir != null) {
                dataDirText.setText("Data: " + dataDir);
            }
        }
    }
}

