package by.likebebras;

import javax.swing.*;
import java.awt.*;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;

final class Editors {
    private static boolean submit(Component owner, Form form, String title, String action, Save save) {
        while (form.confirm(owner, title, action)) {
            try {
                save.run();
                return true;
            } catch (IllegalArgumentException | SQLException ex) {
                Form.error(owner, ex);
            }
        }
        return false;
    }

    static boolean dog(Component owner, Database db, Database.Dog dog) throws SQLException {
        boolean add = dog == null;
        var form = new Form();
        var name = form.text("Кличка", add ? "" : dog.name());
        var breed = form.field("Порода", new JComboBox<>(db.breeds().toArray(Database.Option[]::new)));
        var gender = form.field("Пол", new JComboBox<>(new String[]{"Кобель", "Сука"}));
        if (!add) {
            breed.setSelectedItem(dog.breed());
            gender.setSelectedIndex("male".equals(dog.gender()) ? 0 : 1);
        }
        var birth = form.text("Дата рождения (ГГГГ-ММ-ДД)", add ? "" : dog.birth());
        var color = form.text("Окрас", add ? "" : dog.color());
        var tattoo = form.text("Клеймо", add ? "" : dog.tattoo());
        var price = form.text("Цена, ₽", add || dog.price() == null ? "" : rubles(dog.price()).toPlainString());
        var description = form.text("Описание", add ? "" : dog.description());
        return submit(owner, form, add ? "Новая собака" : "Карточка собаки", "Сохранить", () -> {
            var birthday = Form.date(birth, "Дата рождения");
            if (birthday.isAfter(LocalDate.now(Database.MOSCOW))) {
                throw new IllegalArgumentException("Дата рождения должна быть сегодняшней или более ранней.");
            }
            db.saveDog(new Database.Dog(add ? 0 : dog.id(), (Database.Option) breed.getSelectedItem(),
                    Form.optional(tattoo), Form.required(name, "Кличка"), gender.getSelectedIndex() == 0 ? "male" : "female",
                    (String) gender.getSelectedItem(), birthday.toString(), Form.required(color, "Окрас"),
                    kopecks(Form.optional(price)), add ? "available" : dog.status(),
                    add ? "Доступна" : dog.statusLabel(), Form.optional(description)));
        });
    }

    static BigDecimal rubles(long kopecks) {
        return BigDecimal.valueOf(kopecks, 2);
    }

    static Long kopecks(String value) {
        if (value == null) return null;
        try {
            var amount = new BigDecimal(value.replace(',', '.'));
            if (amount.signum() >= 0) return amount.movePointRight(2).longValueExact();
        } catch (ArithmeticException | NumberFormatException ignored) {
        }
        throw new IllegalArgumentException("Введите неотрицательную цену в рублях с точностью до копейки.");
    }

    static boolean client(Component owner, Database db, Database.Client client) {
        boolean add = client == null;
        var form = new Form();
        var last = form.text("Фамилия", add ? "" : client.last());
        var first = form.text("Имя", add ? "" : client.first());
        var middle = form.text("Отчество", add ? "" : client.middle());
        var phone = form.text("Телефон", add ? "" : client.phone());
        var email = form.text("Электронная почта", add ? "" : client.email());
        var address = form.text("Адрес", add ? "" : client.address());
        var date = form.text("Дата регистрации (ГГГГ-ММ-ДД)",
                add ? LocalDate.now(Database.MOSCOW).toString() : client.registered());
        return submit(owner, form, add ? "Новый клиент" : "Карточка клиента", "Сохранить", () ->
                db.saveClient(new Database.Client(add ? 0 : client.id(), Form.required(last, "Фамилия"),
                        Form.required(first, "Имя"), Form.optional(middle), Form.required(phone, "Телефон"),
                        Form.optional(email), Form.optional(address), Form.date(date, "Дата регистрации").toString())));
    }

    static boolean reservation(Component owner, Database db, Database.Dog dog) throws SQLException {
        var form = new Form();
        form.field("Собака", new JLabel(dog.name() + " · № " + dog.id()));
        var clients = db.clients();
        if (clients.isEmpty()) throw new IllegalArgumentException("Сначала добавьте клиента во вкладке «Клиенты».");
        var client = form.field("Клиент", new JComboBox<>(clients.toArray(Database.Client[]::new)));
        var expiry = form.text("По дату включительно (ГГГГ-ММ-ДД)", LocalDate.now(Database.MOSCOW).plusDays(7).toString());
        return submit(owner, form, "Оформление брони", "Забронировать", () ->
                db.reserve(dog.id(), ((Database.Client) client.getSelectedItem()).id(), Form.date(expiry, "Окончание брони")));
    }

    @FunctionalInterface
    private interface Save {
        void run() throws SQLException;
    }
}
