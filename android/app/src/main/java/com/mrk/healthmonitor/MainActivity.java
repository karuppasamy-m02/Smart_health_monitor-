package com.mrk.healthmonitor;

import android.os.Bundle;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.ProgressBar;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentManager;
import androidx.fragment.app.FragmentTransaction;

import com.google.android.material.bottomnavigation.BottomNavigationView;
public final class MainActivity extends AppCompatActivity {
    private BottomNavigationView bottomNavigation;
    private String currentTag;
    private Fragment activeFragment;
    private boolean ready;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        bottomNavigation = findViewById(R.id.bottom_navigation);
        bottomNavigation.setOnItemSelectedListener(item -> {
            if (!ready) {
                return false;
            }
            showTab(item.getItemId());
            return true;
        });
        getSupportFragmentManager().addOnBackStackChangedListener(() -> {
            for (Fragment fragment : getSupportFragmentManager().getFragments()) {
                if (fragment.getId() == R.id.screen_container && fragment.isAdded() && !fragment.isHidden()) {
                    activeFragment = fragment;
                    currentTag = fragment.getTag();
                }
            }
        });
        showLoading();

        HealthMonitorApplication application = (HealthMonitorApplication) getApplication();
        application.getIoExecutor().execute(() -> {
            try {
                DemoDataRepository.seedIfEmpty(this, application.getRecordStore());
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    ready = true;
                    bottomNavigation.setSelectedItemId(R.id.nav_dashboard);
                });
            } catch (android.database.SQLException exception) {
                runOnUiThread(() -> {
                    if (!isFinishing() && !isDestroyed()) {
                        ready = true;
                        showError("Local data could not be loaded.");
                    }
                });
            }
        });
    }

    public void showWarnings() {
        showSubScreen(new WarningCenterFragment(), "screen_warnings");
    }

    public void showCloudSetup() {
        showSubScreen(new CloudSetupFragment(), "screen_cloud_setup");
    }

    public void showTab(int itemId) {
        FragmentManager manager = getSupportFragmentManager();
        while (manager.getBackStackEntryCount() > 0) {
            manager.popBackStackImmediate();
        }
        Fragment fragment;
        String tag;
        if (itemId == R.id.nav_live_data) {
            fragment = new LiveDataFragment();
            tag = "tab_live_data";
        } else if (itemId == R.id.nav_analytics) {
            fragment = new AnalyticsFragment();
            tag = "tab_analytics";
        } else if (itemId == R.id.nav_history) {
            fragment = new HistoryFragment();
            tag = "tab_history";
        } else if (itemId == R.id.nav_settings) {
            fragment = new SettingsFragment();
            tag = "tab_settings";
        } else {
            fragment = new DashboardFragment();
            tag = "tab_dashboard";
        }
        show(tag, fragment, false);
    }

    public void selectTab(int itemId) {
        if (bottomNavigation.getSelectedItemId() == itemId) {
            showTab(itemId);
        } else {
            bottomNavigation.setSelectedItemId(itemId);
        }
    }

    private void showSubScreen(Fragment fragment, String tag) {
        if (ready) {
            show(tag, fragment, true);
        }
    }

    private void show(String tag, Fragment fragment, boolean addToBackStack) {
        FragmentManager manager = getSupportFragmentManager();
        Fragment target = manager.findFragmentByTag(tag);
        FragmentTransaction transaction = manager.beginTransaction()
                .setReorderingAllowed(true);
        if (activeFragment != null && activeFragment != target) {
            transaction.hide(activeFragment);
        }
        if (target == null) {
            transaction.add(R.id.screen_container, fragment, tag);
            activeFragment = fragment;
        } else {
            transaction.show(target);
            activeFragment = target;
        }
        if (addToBackStack) {
            transaction.addToBackStack(tag);
        }
        transaction.commit();
        currentTag = tag;
    }

    @Override
    public void onBackPressed() {
        FragmentManager manager = getSupportFragmentManager();
        if (manager.getBackStackEntryCount() > 0) {
            manager.popBackStack();
            return;
        }
        if (!"tab_dashboard".equals(currentTag)) {
            selectTab(R.id.nav_dashboard);
            return;
        }
        super.onBackPressed();
    }

    private void showLoading() {
        FrameLayout container = findViewById(R.id.screen_container);
        ProgressBar progressBar = new ProgressBar(this);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                android.view.Gravity.CENTER);
        container.removeAllViews();
        container.addView(progressBar, params);
    }

    private void showError(String message) {
        FrameLayout container = findViewById(R.id.screen_container);
        container.removeAllViews();
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
        View errorView = ScreenUi.emptyState(this, "Local data unavailable", message);
        container.addView(errorView);
    }

}
