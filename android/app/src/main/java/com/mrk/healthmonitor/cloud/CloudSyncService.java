package com.mrk.healthmonitor.cloud;

import com.mrk.healthmonitor.data.HealthDataMapping;
import com.mrk.healthmonitor.data.HealthRecord;
import com.mrk.healthmonitor.data.HealthRecordMapper;
import com.mrk.healthmonitor.data.HealthRecordStore;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.List;
import android.util.Base64;

public final class CloudSyncService {
    private static final int MAX_RESPONSE_CHARS = 5 * 1024 * 1024;
    private final HealthRecordMapper mapper = new HealthRecordMapper();

    public TestResult testConnection(CloudProfileStore.Profile profile)
            throws IOException, CloudProfileStore.ProfileException {
        HttpURLConnection connection = openConnection(profile);
        long start = System.nanoTime();
        try {
            int status = connection.getResponseCode();
            long durationMillis = (System.nanoTime() - start) / 1_000_000L;
            return new TestResult(status, durationMillis);
        } finally {
            connection.disconnect();
        }
    }

    public SyncResult sync(
            CloudProfileStore.Profile profile,
            HealthRecordStore recordStore)
            throws IOException, HealthRecordMapper.MappingException, CloudProfileStore.ProfileException {
        HttpURLConnection connection = openConnection(profile);
        try {
            int status = connection.getResponseCode();
            if (status < 200 || status >= 300) {
                throw new HttpStatusException(status);
            }
            String json = readResponse(connection.getInputStream());
            HealthDataMapping defaults = HealthDataMapping.defaults();
            HealthDataMapping mapping = new HealthDataMapping(
                    profile.responsePath,
                    "",
                    defaults.getFieldPaths());
            List<HealthRecord> parsed = mapper.parseResponse(json, mapping);
            int inserted = recordStore.insertRecords(parsed);
            return new SyncResult(status, parsed.size(), inserted, json);
        } finally {
            connection.disconnect();
        }
    }

    private static HttpURLConnection openConnection(CloudProfileStore.Profile profile)
            throws IOException, CloudProfileStore.ProfileException {
        CloudProfileStore.validate(profile);
        String base = profile.baseUrl.endsWith("/")
                ? profile.baseUrl.substring(0, profile.baseUrl.length() - 1)
                : profile.baseUrl;
        String endpoint = profile.endpoint.startsWith("/")
                ? profile.endpoint.substring(1)
                : profile.endpoint;
        String urlText = endpoint.isEmpty() ? base : base + "/" + endpoint;
        HttpURLConnection connection = (HttpURLConnection) new URL(urlText).openConnection();
        connection.setRequestMethod("GET");
        connection.setConnectTimeout(profile.timeoutMillis);
        connection.setReadTimeout(profile.timeoutMillis);
        connection.setUseCaches(false);
        connection.setRequestProperty("Accept", "application/json");
        setAuthentication(connection, profile);
        return connection;
    }

    private static void setAuthentication(
            HttpURLConnection connection,
            CloudProfileStore.Profile profile) {
        if ("Bearer token".equals(profile.authType)) {
            connection.setRequestProperty("Authorization", "Bearer " + profile.secret);
        } else if ("API key".equals(profile.authType)) {
            connection.setRequestProperty("apikey", profile.secret);
        } else if ("Basic auth".equals(profile.authType)) {
            String encoded = Base64.encodeToString(
                    profile.secret.getBytes(StandardCharsets.UTF_8),
                    Base64.NO_WRAP);
            connection.setRequestProperty("Authorization", "Basic " + encoded);
        }
    }

    private static String readResponse(InputStream input) throws IOException {
        try (BufferedReader reader = new BufferedReader(
                new InputStreamReader(input, StandardCharsets.UTF_8))) {
            StringBuilder response = new StringBuilder();
            char[] buffer = new char[8_192];
            int count;
            while ((count = reader.read(buffer)) != -1) {
                if (response.length() + count > MAX_RESPONSE_CHARS) {
                    throw new IOException("The response is larger than the 5 MB limit.");
                }
                response.append(buffer, 0, count);
            }
            return response.toString();
        }
    }

    public static final class TestResult {
        public final int statusCode;
        public final long durationMillis;

        private TestResult(int statusCode, long durationMillis) {
            this.statusCode = statusCode;
            this.durationMillis = durationMillis;
        }
    }

    public static final class SyncResult {
        public final int statusCode;
        public final int recordsReceived;
        public final int recordsInserted;
        public final String rawResponse;

        private SyncResult(
                int statusCode,
                int recordsReceived,
                int recordsInserted,
                String rawResponse) {
            this.statusCode = statusCode;
            this.recordsReceived = recordsReceived;
            this.recordsInserted = recordsInserted;
            this.rawResponse = rawResponse;
        }
    }

    public static final class HttpStatusException extends IOException {
        private static final long serialVersionUID = 1L;
        private final int statusCode;

        private HttpStatusException(int statusCode) {
            super("The server returned HTTP " + statusCode + ".");
            this.statusCode = statusCode;
        }

        public int getStatusCode() {
            return statusCode;
        }
    }
}
