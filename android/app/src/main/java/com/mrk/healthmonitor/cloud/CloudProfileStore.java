package com.mrk.healthmonitor.cloud;

import android.content.Context;
import android.content.SharedPreferences;

import androidx.security.crypto.EncryptedSharedPreferences;
import androidx.security.crypto.MasterKey;

import java.io.IOException;
import java.net.URI;
import java.net.URISyntaxException;
import java.security.GeneralSecurityException;

public final class CloudProfileStore {
    private static final String PROFILE_PREFERENCES = "cloud_profile";
    private static final String SECURE_PREFERENCES = "cloud_profile_secrets";

    private CloudProfileStore() {
    }

    public static Profile load(Context context) throws ProfileException {
        SharedPreferences profile = context.getApplicationContext().getSharedPreferences(
                PROFILE_PREFERENCES,
                Context.MODE_PRIVATE);
        SharedPreferences secrets = securePreferences(context);
        return new Profile(
                profile.getString("name", ""),
                profile.getString("provider", "Custom REST API"),
                profile.getString("base_url", ""),
                profile.getString("endpoint", ""),
                profile.getString("auth_type", "None"),
                secrets.getString("secret", ""),
                profile.getString("response_path", ""),
                profile.getInt("timeout_ms", 10000));
    }

    public static void save(Context context, Profile profile) throws ProfileException {
        validate(profile);
        context.getApplicationContext().getSharedPreferences(
                        PROFILE_PREFERENCES,
                        Context.MODE_PRIVATE)
                .edit()
                .putString("name", profile.name)
                .putString("provider", profile.provider)
                .putString("base_url", profile.baseUrl)
                .putString("endpoint", profile.endpoint)
                .putString("auth_type", profile.authType)
                .putString("response_path", profile.responsePath)
                .putInt("timeout_ms", profile.timeoutMillis)
                .apply();

        securePreferences(context).edit().putString("secret", profile.secret).apply();
    }

    public static void validate(Profile profile) throws ProfileException {
        if (profile.name.trim().isEmpty()) {
            throw new ProfileException("Enter a profile name.");
        }
        try {
            URI uri = new URI(profile.baseUrl.trim());
            String scheme = uri.getScheme();
            if (uri.getHost() == null
                    || !("https".equalsIgnoreCase(scheme) || "http".equalsIgnoreCase(scheme))
                    || uri.getUserInfo() != null) {
                throw new ProfileException("Enter a valid HTTP or HTTPS base URL.");
            }
        } catch (URISyntaxException exception) {
            throw new ProfileException("Enter a valid HTTP or HTTPS base URL.", exception);
        }
        if (profile.timeoutMillis < 1_000 || profile.timeoutMillis > 60_000) {
            throw new ProfileException("Timeout must be between 1 and 60 seconds.");
        }
        if (!"None".equals(profile.authType) && profile.secret.trim().isEmpty()) {
            throw new ProfileException("Enter the credential for the selected authentication type.");
        }
        if (!"None".equals(profile.authType)
                && !"https".equalsIgnoreCase(profile.baseUrl.trim().substring(
                0, profile.baseUrl.trim().indexOf("://")))) {
            throw new ProfileException("Use HTTPS when sending credentials.");
        }
    }

    private static SharedPreferences securePreferences(Context context) throws ProfileException {
        try {
            MasterKey masterKey = new MasterKey.Builder(context.getApplicationContext())
                    .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
                    .build();
            return EncryptedSharedPreferences.create(
                    context.getApplicationContext(),
                    SECURE_PREFERENCES,
                    masterKey,
                    EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
                    EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM);
        } catch (GeneralSecurityException | IOException exception) {
            throw new ProfileException("Secure credential storage is unavailable.", exception);
        }
    }

    public static final class Profile {
        public final String name;
        public final String provider;
        public final String baseUrl;
        public final String endpoint;
        public final String authType;
        public final String secret;
        public final String responsePath;
        public final int timeoutMillis;

        public Profile(
                String name,
                String provider,
                String baseUrl,
                String endpoint,
                String authType,
                String secret,
                String responsePath,
                int timeoutMillis) {
            this.name = safe(name);
            this.provider = safe(provider);
            this.baseUrl = safe(baseUrl);
            this.endpoint = safe(endpoint);
            this.authType = safe(authType);
            this.secret = safe(secret);
            this.responsePath = safe(responsePath);
            this.timeoutMillis = timeoutMillis;
        }

        private static String safe(String value) {
            return value == null ? "" : value;
        }
    }

    public static final class ProfileException extends Exception {
        private static final long serialVersionUID = 1L;

        public ProfileException(String message) {
            super(message);
        }

        public ProfileException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
