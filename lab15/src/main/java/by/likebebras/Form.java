package by.likebebras;

import javax.swing.*;
import java.awt.*;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;

final class Form extends JPanel {
    private int row;

    Form() {
        super(new GridBagLayout());
    }

    <T extends JComponent> T field(String label, T component) {
        var c = new GridBagConstraints();
        c.gridy = row++;
        c.anchor = GridBagConstraints.LINE_START;
        c.insets = new Insets(4, 4, 4, 10);
        var text = new JLabel(label);
        text.setLabelFor(component);
        c.gridx = 0;
        add(text, c);
        c.gridx = 1;
        c.weightx = 1;
        c.fill = GridBagConstraints.HORIZONTAL;
        add(component, c);
        return component;
    }

    JTextField text(String label, String value) {
        return field(label, new JTextField(value, 24));
    }

    boolean confirm(Component owner, String title, String action) {
        Object[] buttons = {action, "Отмена"};
        return JOptionPane.showOptionDialog(owner, this, title, JOptionPane.OK_CANCEL_OPTION,
                JOptionPane.PLAIN_MESSAGE, null, buttons, buttons[0]) == 0;
    }

    static String optional(JTextField field) {
        String text = field.getText().strip();
        return text.isEmpty() ? null : text;
    }

    static String required(JTextField field, String label) {
        String value = optional(field);
        if (value == null) throw new IllegalArgumentException("Заполните поле «" + label + "».");
        return value;
    }

    static LocalDate date(JTextField field, String label) {
        try {
            return LocalDate.parse(required(field, label));
        } catch (DateTimeParseException ex) {
            throw new IllegalArgumentException("Введите поле «" + label + "» в формате ГГГГ-ММ-ДД.");
        }
    }

    static void error(Component owner, Exception ex) {
        String message = ex.getMessage();
        if (message != null && message.contains("dogs.tattoo")) message = "Собака с таким клеймом уже есть в базе.";
        JOptionPane.showMessageDialog(owner, message, "Не удалось выполнить действие", JOptionPane.ERROR_MESSAGE);
    }
}
