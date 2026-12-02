package by.likebebras;

import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.sql.SQLException;

final class Account {
    private static final int ITERATIONS = 600_000;
    private final Database db;

    Account(Database db) throws SQLException {
        this.db = db;
        try (var conn = db.open(); var stmt = conn.createStatement()) {
            stmt.executeUpdate("""
                    CREATE TABLE IF NOT EXISTS app_account (
                        id INTEGER PRIMARY KEY CHECK (id = 1),
                        login TEXT NOT NULL, salt BLOB NOT NULL, hash BLOB NOT NULL
                    ) STRICT
                    """);
        }
    }

    boolean exists() throws SQLException {
        try (var conn = db.open(); var stmt = conn.createStatement();
             var rs = stmt.executeQuery("SELECT 1 FROM app_account WHERE id=1")) {
            return rs.next();
        }
    }

    void create(String login, char[] password) throws SQLException, GeneralSecurityException {
        if (login.isBlank() || password.length < 8) {
            throw new IllegalArgumentException("Введите логин и пароль длиной от 8 символов.");
        }
        byte[] salt = new byte[16];
        new SecureRandom().nextBytes(salt);
        try (var conn = db.open();
             var stmt = conn.prepareStatement("INSERT INTO app_account(id,login,salt,hash) VALUES(1,?,?,?)")) {
            stmt.setString(1, login);
            stmt.setBytes(2, salt);
            stmt.setBytes(3, hash(password, salt));
            stmt.executeUpdate();
        }
    }

    boolean verify(String login, char[] password) throws SQLException, GeneralSecurityException {
        try (var conn = db.open(); var stmt = conn.prepareStatement("SELECT salt,hash FROM app_account WHERE login=?")) {
            stmt.setString(1, login);
            try (var rs = stmt.executeQuery()) {
                return rs.next() && MessageDigest.isEqual(rs.getBytes("hash"), hash(password, rs.getBytes("salt")));
            }
        }
    }

    private static byte[] hash(char[] password, byte[] salt) throws GeneralSecurityException {
        var spec = new PBEKeySpec(password, salt, ITERATIONS, 256);
        try {
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
        } finally {
            spec.clearPassword();
        }
    }
}
