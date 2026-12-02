package by.likebebras;

import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.*;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

final class Database {
    static final ZoneId MOSCOW = ZoneId.of("Europe/Moscow");
    private static final DateTimeFormatter TIMESTAMP = DateTimeFormatter.ofPattern("uuuu-MM-dd HH:mm:ss");
    private final String url;

    Database(Path file) throws SQLException {
        if (!Files.isRegularFile(file)) {
            throw new SQLException("Файл базы не найден: " + file.toAbsolutePath()
                    + "\nУкажите папку проекта lab15 как рабочую папку запуска.");
        }
        url = "jdbc:sqlite:" + file.toAbsolutePath().toUri().toASCIIString() + "?mode=rw";
    }

    Connection open() throws SQLException {
        var config = new org.sqlite.SQLiteConfig();
        config.enforceForeignKeys(true);
        config.setBusyTimeout(3000);
        return DriverManager.getConnection(url, config.toProperties());
    }

    record Option(long id, String name) {
        @Override public String toString() { return name; }
    }

    record Dog(long id, Option breed, String tattoo, String name, String gender, String genderLabel,
               String birth, String color, Long price, String status, String statusLabel, String description) {}

    record Client(long id, String last, String first, String middle, String phone, String email,
                  String address, String registered) {
        @Override public String toString() {
            return last + " " + first + (middle == null ? "" : " " + middle) + " · № " + id;
        }
    }

    record Booking(long id, long dogId, String dog, String client, String created, String expires,
                   String state, String stateLabel) {}

    @FunctionalInterface
    private interface RowReader<T> { T read(ResultSet rs) throws SQLException; }

    private <T> List<T> list(String sql, RowReader<T> reader) throws SQLException {
        try (var conn = open(); var statement = conn.createStatement(); var rs = statement.executeQuery(sql)) {
            List<T> rows = new ArrayList<>();
            while (rs.next()) rows.add(reader.read(rs));
            return rows;
        }
    }

    List<Option> breeds() throws SQLException {
        return list("SELECT breed_id, name FROM breeds ORDER BY name", rs -> new Option(rs.getLong(1), rs.getString(2)));
    }

    List<Dog> dogs() throws SQLException {
        return list("""
                SELECT d.*, b.name AS breed_name, g.name AS gender_label, s.name AS status_label
                FROM dogs d JOIN breeds b USING (breed_id)
                JOIN dog_genders g ON g.code = d.gender JOIN dog_statuses s ON s.code = d.status
                ORDER BY d.dog_id
                """, rs -> {
            long price = rs.getLong("asking_price");
            Long nullablePrice = rs.wasNull() ? null : price;
            return new Dog(rs.getLong("dog_id"), new Option(rs.getLong("breed_id"), rs.getString("breed_name")),
                    rs.getString("tattoo"), rs.getString("name"), rs.getString("gender"), rs.getString("gender_label"),
                    rs.getString("birth_date"), rs.getString("color"), nullablePrice, rs.getString("status"),
                    rs.getString("status_label"), rs.getString("description"));
        });
    }

    List<Client> clients() throws SQLException {
        return list("SELECT * FROM clients ORDER BY last_name, first_name, client_id", rs -> new Client(
                rs.getLong("client_id"), rs.getString("last_name"), rs.getString("first_name"),
                rs.getString("middle_name"), rs.getString("phone"), rs.getString("email"),
                rs.getString("address"), rs.getString("registered_at")));
    }

    List<Booking> bookings() throws SQLException {
        return list("""
                SELECT b.booking_id, b.dog_id, d.name, c.last_name || ' ' || c.first_name || ' · № ' || c.client_id,
                       b.created_at, b.expires_at, b.state, s.name
                FROM bookings b JOIN dogs d USING (dog_id) JOIN clients c USING (client_id)
                JOIN booking_states s ON s.code = b.state ORDER BY b.booking_id DESC
                """, rs -> new Booking(rs.getLong(1), rs.getLong(2), rs.getString(3), rs.getString(4),
                rs.getString(5), rs.getString(6), rs.getString(7), rs.getString(8)));
    }

    private static int change(Connection conn, String sql, Object... values) throws SQLException {
        try (var statement = conn.prepareStatement(sql)) {
            for (int i = 0; i < values.length; i++) statement.setObject(i + 1, values[i]);
            return statement.executeUpdate();
        }
    }

    void saveDog(Dog dog) throws SQLException {
        boolean insert = dog.id() == 0;
        String sql = insert ? """
                INSERT INTO dogs (breed_id,tattoo,name,gender,birth_date,color,asking_price,description)
                VALUES (?,?,?,?,?,?,?,?)
                """ : """
                UPDATE dogs SET breed_id=?,tattoo=?,name=?,gender=?,birth_date=?,color=?,asking_price=?,description=?
                WHERE dog_id=?
                """;
        try (var conn = open()) {
            var values = new ArrayList<Object>(java.util.Arrays.asList(dog.breed().id(), dog.tattoo(), dog.name(),
                    dog.gender(), dog.birth(), dog.color(), dog.price(), dog.description()));
            if (!insert) values.add(dog.id());
            requireOne(change(conn, sql, values.toArray()), "Карточка собаки больше не существует.");
        }
    }

    void saveClient(Client client) throws SQLException {
        boolean insert = client.id() == 0;
        String sql = insert ? """
                INSERT INTO clients (last_name,first_name,middle_name,phone,email,address,registered_at)
                VALUES (?,?,?,?,?,?,?)
                """ : """
                UPDATE clients SET last_name=?,first_name=?,middle_name=?,phone=?,email=?,address=?,registered_at=?
                WHERE client_id=?
                """;
        try (var conn = open()) {
            var values = new ArrayList<Object>(java.util.Arrays.asList(client.last(), client.first(), client.middle(),
                    client.phone(), client.email(), client.address(), client.registered()));
            if (!insert) values.add(client.id());
            requireOne(change(conn, sql, values.toArray()), "Карточка клиента больше не существует.");
        }
    }

    private static void requireOne(int count, String message) throws SQLException {
        if (count != 1) throw new SQLException(message);
    }

    @FunctionalInterface
    private interface Transaction { void run(Connection conn) throws SQLException; }

    private void transaction(Transaction work) throws SQLException {
        try (var conn = open()) {
            conn.setAutoCommit(false);
            try {
                work.run(conn);
                conn.commit();
            } catch (SQLException | RuntimeException ex) {
                conn.rollback();
                throw ex;
            }
        }
    }

    void reserve(long dogId, long clientId, LocalDate through) throws SQLException {
        LocalDateTime now = LocalDateTime.now(MOSCOW).withNano(0);
        LocalDateTime end = through.atTime(23, 59, 59);
        if (!end.isAfter(now)) throw new IllegalArgumentException("Укажите сегодняшний или будущий день окончания.");
        transaction(conn -> {
            requireOne(change(conn, """
                    UPDATE dogs SET status='reserved' WHERE dog_id=? AND status='available'
                    AND NOT EXISTS (SELECT 1 FROM sales WHERE dog_id=dogs.dog_id)
                    """, dogId), "Собака уже недоступна для бронирования.");
            change(conn, "INSERT INTO bookings(dog_id,client_id,created_at,expires_at) VALUES(?,?,?,?)",
                    dogId, clientId, now.format(TIMESTAMP), end.format(TIMESTAMP));
        });
    }

    void cancel(Booking booking) throws SQLException {
        transaction(conn -> {
            requireOne(change(conn, "UPDATE bookings SET state='cancelled' WHERE booking_id=? AND dog_id=? AND state='active'",
                    booking.id(), booking.dogId()), "Бронь уже закрыта.");
            requireOne(change(conn, """
                    UPDATE dogs SET status='available' WHERE dog_id=? AND status='reserved'
                    AND NOT EXISTS (SELECT 1 FROM sales WHERE dog_id=dogs.dog_id)
                    """, booking.dogId()), "Невозможно освободить собаку с её текущим статусом.");
        });
    }
}
