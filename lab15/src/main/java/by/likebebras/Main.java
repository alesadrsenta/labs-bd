package by.likebebras;

import javax.swing.*;
import java.nio.file.Path;
import java.security.GeneralSecurityException;
import java.sql.SQLException;
import java.util.Arrays;

public final class Main {
    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> {
            try {
                UIManager.setLookAndFeel(UIManager.getSystemLookAndFeelClassName());
                var db = new Database(Path.of("data", "kennel.sqlite"));
                showLogin(db, new Account(db));
            } catch (Exception ex) {
                Form.error(null, ex);
            }
        });
    }

    static void showLogin(Database db, Account account) throws SQLException, GeneralSecurityException {
        var form = new Form();
        var login = form.text("Логин", "");
        var password = form.field("Пароль", new JPasswordField(24));
        boolean setup = !account.exists();
        var confirmation = new JPasswordField(24);
        if (setup) form.field("Повторите пароль", confirmation);
        String title = setup ? "Питомник · Создание учётной записи" : "Питомник · Вход";
        while (form.confirm(null, title, setup ? "Создать и войти" : "Войти")) {
            char[] pass = password.getPassword();
            char[] repeat = confirmation.getPassword();
            try {
                String name = Form.required(login, "Логин");
                if (setup) {
                    if (!Arrays.equals(pass, repeat)) throw new IllegalArgumentException("Пароли должны совпадать.");
                    account.create(name, pass);
                } else if (!account.verify(name, pass)) {
                    throw new IllegalArgumentException("Неверный логин или пароль.");
                }
                new KennelWindow(db, account, name).setVisible(true);
                return;
            } catch (IllegalArgumentException ex) {
                Form.error(null, ex);
            } finally {
                Arrays.fill(pass, '\0');
                Arrays.fill(repeat, '\0');
                password.setText("");
                confirmation.setText("");
            }
        }
    }
}
