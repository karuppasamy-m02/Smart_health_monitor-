package com.mrk.healthmonitor;

import android.os.Bundle;
import android.text.InputType;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.mrk.healthmonitor.cloud.CloudProfileStore;
import com.mrk.healthmonitor.cloud.CloudSyncService;

public final class CloudSetupFragment extends Fragment {
    private EditText nameInput;
    private EditText baseUrlInput;
    private EditText endpointInput;
    private EditText secretInput;
    private EditText responsePathInput;
    private EditText timeoutInput;
    private Spinner providerSpinner;
    private Spinner authSpinner;
    private TextView statusView;
    private boolean requestRunning;

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(requireContext(), content, "Cloud Settings", "Connect a JSON REST endpoint.");
        content.addView(ScreenUi.text(
                requireContext(),
                "Test Connection makes a real network request. Credentials are encrypted on this device.",
                13,
                R.color.text_secondary,
                false));

        providerSpinner = addSpinner(content, new String[]{
                "Custom REST API", "Firebase REST", "Supabase REST", "AWS API Gateway", "Other"
        });
        nameInput = addInput(content, "Profile name", InputType.TYPE_CLASS_TEXT);
        baseUrlInput = addInput(content, "Base URL (HTTPS)", InputType.TYPE_TEXT_VARIATION_URI);
        endpointInput = addInput(content, "Endpoint path", InputType.TYPE_TEXT_VARIATION_URI);
        authSpinner = addSpinner(content, new String[]{"None", "Bearer token", "API key", "Basic auth"});
        secretInput = addInput(
                content,
                "Token, API key, or username:password",
                InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        responsePathInput = addInput(content, "Response root path (optional)", InputType.TYPE_CLASS_TEXT);
        timeoutInput = addInput(content, "Timeout (seconds)", InputType.TYPE_CLASS_NUMBER);
        statusView = ScreenUi.text(requireContext(), "Cloud not connected", 14, R.color.text_secondary, false);
        content.addView(statusView);

        content.addView(ScreenUi.button(requireContext(), "Save Configuration", view -> saveProfile()));
        content.addView(ScreenUi.button(requireContext(), "Test Connection", view -> testConnection()));
        content.addView(ScreenUi.button(requireContext(), "Sync Cloud Data", view -> syncCloudData()));
        loadProfile();
        return scroll;
    }

    private EditText addInput(LinearLayout parent, String hint, int inputType) {
        EditText input = new EditText(requireContext());
        input.setHint(hint);
        input.setInputType(inputType);
        input.setSingleLine(true);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = ScreenUi.dp(requireContext(), 6);
        parent.addView(input, params);
        return input;
    }

    private Spinner addSpinner(LinearLayout parent, String[] choices) {
        Spinner spinner = new Spinner(requireContext());
        spinner.setAdapter(new ArrayAdapter<>(
                requireContext(),
                android.R.layout.simple_spinner_dropdown_item,
                choices));
        parent.addView(spinner, new LinearLayout.LayoutParams(-1, -2));
        return spinner;
    }

    private void loadProfile() {
        try {
            CloudProfileStore.Profile profile = CloudProfileStore.load(requireContext());
            nameInput.setText(profile.name);
            baseUrlInput.setText(profile.baseUrl);
            endpointInput.setText(profile.endpoint);
            secretInput.setText(profile.secret);
            responsePathInput.setText(profile.responsePath);
            timeoutInput.setText(String.valueOf(Math.max(1, profile.timeoutMillis / 1_000)));
            select(providerSpinner, profile.provider);
            select(authSpinner, profile.authType);
        } catch (CloudProfileStore.ProfileException exception) {
            statusView.setText(exception.getMessage());
        }
    }

    private void saveProfile() {
        try {
            CloudProfileStore.save(requireContext(), readProfile());
            statusView.setText("Configuration saved.");
            Toast.makeText(requireContext(), "Configuration saved.", Toast.LENGTH_SHORT).show();
        } catch (CloudProfileStore.ProfileException exception) {
            statusView.setText(exception.getMessage());
            Toast.makeText(requireContext(), exception.getMessage(), Toast.LENGTH_LONG).show();
        }
    }

    private void testConnection() {
        runRequest(false);
    }

    private void syncCloudData() {
        runRequest(true);
    }

    private void runRequest(boolean sync) {
        if (requestRunning) {
            return;
        }
        final CloudProfileStore.Profile profile;
        try {
            profile = readProfile();
            CloudProfileStore.validate(profile);
        } catch (CloudProfileStore.ProfileException exception) {
            statusView.setText(exception.getMessage());
            return;
        }
        requestRunning = true;
        statusView.setText(sync ? "Fetching data..." : "Testing connection...");
        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        android.content.Context appContext = requireContext().getApplicationContext();
        application.getIoExecutor().execute(() -> {
            try {
                CloudSyncService service = new CloudSyncService();
                if (sync) {
                    CloudProfileStore.save(appContext, profile);
                    CloudSyncService.SyncResult result = service.sync(profile, application.getRecordStore());
                    postStatus("Sync completed · HTTP " + result.statusCode
                            + " · " + result.recordsInserted + " new records.", true);
                } else {
                    CloudSyncService.TestResult result = service.testConnection(profile);
                    String message = result.statusCode >= 200 && result.statusCode < 300
                            ? "Connected · HTTP " + result.statusCode + " · "
                            + result.durationMillis + " ms."
                            : "HTTP " + result.statusCode + " · " + result.durationMillis + " ms.";
                    postStatus(message, false);
                }
            } catch (CloudProfileStore.ProfileException exception) {
                postStatus(exception.getMessage(), false);
            } catch (CloudSyncService.HttpStatusException exception) {
                postStatus(exception.getMessage(), false);
            } catch (com.mrk.healthmonitor.data.HealthRecordMapper.MappingException exception) {
                postStatus("Connection succeeded, but the JSON mapping needs review.", false);
            } catch (java.net.SocketTimeoutException exception) {
                postStatus("Connection timed out.", false);
            } catch (java.net.UnknownHostException exception) {
                postStatus("Server not found. Check the URL and network.", false);
            } catch (java.io.IOException exception) {
                postStatus("Connection failed. Check the URL and network.", false);
            }
        });
    }

    private void postStatus(String message, boolean synced) {
        if (!isAdded()) {
            return;
        }
        requireActivity().runOnUiThread(() -> {
            requestRunning = false;
            statusView.setText(message);
            if (synced) {
                Toast.makeText(requireContext(), message, Toast.LENGTH_LONG).show();
            }
        });
    }

    private CloudProfileStore.Profile readProfile() throws CloudProfileStore.ProfileException {
        String timeout = timeoutInput.getText().toString().trim();
        int timeoutSeconds;
        try {
            timeoutSeconds = timeout.isEmpty() ? 10 : Integer.parseInt(timeout);
        } catch (NumberFormatException exception) {
            throw new CloudProfileStore.ProfileException("Timeout must be a whole number of seconds.");
        }
        return new CloudProfileStore.Profile(
                nameInput.getText().toString(),
                providerSpinner.getSelectedItem().toString(),
                baseUrlInput.getText().toString().trim(),
                endpointInput.getText().toString().trim(),
                authSpinner.getSelectedItem().toString(),
                secretInput.getText().toString(),
                responsePathInput.getText().toString().trim(),
                timeoutSeconds * 1_000);
    }

    private static void select(Spinner spinner, String value) {
        for (int index = 0; index < spinner.getCount(); index++) {
            if (value.equals(spinner.getItemAtPosition(index))) {
                spinner.setSelection(index);
                return;
            }
        }
    }
}
