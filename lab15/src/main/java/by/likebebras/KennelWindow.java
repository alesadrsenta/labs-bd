package by.likebebras;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import javax.swing.table.AbstractTableModel;
import java.awt.*;
import java.util.List;
import java.util.function.Function;

final class KennelWindow extends JFrame {
    private final Database db;
    private final JLabel status = new JLabel(" ");
    private final JTabbedPane tabs = new JTabbedPane();
    private final Grid<Database.Dog> dogs = new Grid<>(
            new String[]{"№", "Кличка", "Порода", "Пол", "Дата рождения", "Окрас", "Клеймо", "Цена, ₽", "Статус"},
            d -> new Object[]{d.id(), d.name(), d.breed().name(), d.genderLabel(), d.birth(), d.color(), d.tattoo(),
                    d.price() == null ? null : Editors.rubles(d.price()), d.statusLabel()});
    private final Grid<Database.Client> clients = new Grid<>(
            new String[]{"№", "Фамилия", "Имя", "Отчество", "Телефон", "Эл. почта", "Адрес", "Регистрация"},
            c -> new Object[]{c.id(), c.last(), c.first(), c.middle(), c.phone(), c.email(), c.address(), c.registered()});
    private final Grid<Database.Booking> bookings = new Grid<>(
            new String[]{"№", "Собака", "Клиент", "Оформлена", "Действует до", "Состояние"},
            b -> new Object[]{b.id(), b.dog() + " · № " + b.dogId(), b.client(), b.created(), b.expires(), b.stateLabel()});

    KennelWindow(Database db, Account account, String login) throws java.sql.SQLException {
        super("Питомник собак");
        this.db = db;
        setDefaultCloseOperation(WindowConstants.DISPOSE_ON_CLOSE);
        var root = new JPanel(new BorderLayout(0, 10));
        root.setBorder(new EmptyBorder(14, 16, 12, 16));
        setContentPane(root);

        var header = new JPanel(new BorderLayout());
        var title = new JLabel("Картотека питомника");
        title.setFont(title.getFont().deriveFont(Font.BOLD, 22f));
        header.add(title, BorderLayout.WEST);
        var session = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        session.add(new JLabel(login));
        session.add(button("Выйти", () -> {
            dispose();
            Main.showLogin(db, account);
        }));
        header.add(session, BorderLayout.EAST);
        root.add(header, BorderLayout.NORTH);

        dogs.actions.add(button("Добавить собаку", () -> {
            if (Editors.dog(this, db, null)) refresh("Собака добавлена.");
        }));
        var editDog = button("Изменить", () -> {
            if (Editors.dog(this, db, dogs.selected())) refresh("Карточка собаки сохранена.");
        });
        var reserve = button("Забронировать", () -> {
            if (Editors.reservation(this, db, dogs.selected())) {
                refresh("Бронь оформлена.");
                tabs.setSelectedComponent(bookings);
            }
        });
        dogs.actions.add(editDog);
        dogs.actions.add(reserve);
        Runnable dogButtons = () -> {
            var dog = dogs.selected();
            editDog.setEnabled(dog != null);
            reserve.setEnabled(dog != null && "available".equals(dog.status()));
        };
        dogs.onSelection(dogButtons);

        clients.actions.add(button("Добавить клиента", () -> {
            if (Editors.client(this, db, null)) refresh("Клиент добавлен.");
        }));
        var editClient = button("Изменить", () -> {
            if (Editors.client(this, db, clients.selected())) refresh("Карточка клиента сохранена.");
        });
        clients.actions.add(editClient);
        clients.onSelection(() -> editClient.setEnabled(clients.selected() != null));

        var cancel = button("Отменить бронь", () -> {
            var booking = bookings.selected();
            int choice = JOptionPane.showOptionDialog(this,
                    "Отменить бронь № " + booking.id() + " на собаку «" + booking.dog() + "»?",
                    "Отмена брони", JOptionPane.YES_NO_OPTION, JOptionPane.QUESTION_MESSAGE, null,
                    new Object[]{"Отменить бронь", "Назад"}, "Назад");
            if (choice == 0) {
                db.cancel(booking);
                refresh("Бронь отменена.");
            }
        });
        bookings.actions.add(cancel);
        bookings.onSelection(() -> cancel.setEnabled(bookings.selected() != null
                && "active".equals(bookings.selected().state())));

        tabs.addTab("Собаки", dogs);
        tabs.addTab("Клиенты", clients);
        tabs.addTab("Бронирования", bookings);
        root.add(tabs, BorderLayout.CENTER);
        var footer = new JPanel(new BorderLayout());
        footer.add(status, BorderLayout.WEST);
        footer.add(button("Обновить", () -> refresh("Данные обновлены.")), BorderLayout.EAST);
        root.add(footer, BorderLayout.SOUTH);
        refresh("");
        setSize(1060, 610);
        setLocationRelativeTo(null);
    }

    private void refresh(String message) throws java.sql.SQLException {
        var allDogs = db.dogs();
        var allClients = db.clients();
        var allBookings = db.bookings();
        dogs.replace(allDogs);
        clients.replace(allClients);
        bookings.replace(allBookings);
        status.setText((message.isEmpty() ? "" : message + "   ") + "Собак: " + allDogs.size()
                + "     Клиентов: " + allClients.size() + "     Бронирований: " + allBookings.size());
    }

    @FunctionalInterface
    private interface Action { void run() throws Exception; }

    private JButton button(String label, Action action) {
        var button = new JButton(label);
        button.addActionListener(e -> {
            try {
                action.run();
            } catch (Exception ex) {
                Form.error(this, ex);
            }
        });
        return button;
    }

    private static final class Grid<T> extends JPanel {
        private List<T> rows = List.of();
        private final JTable table;
        private final JPanel actions = new JPanel(new FlowLayout(FlowLayout.LEFT));

        Grid(String[] columns, Function<T, Object[]> cells) {
            super(new BorderLayout());
            table = new JTable(new AbstractTableModel() {
                @Override public int getRowCount() { return rows.size(); }
                @Override public int getColumnCount() { return columns.length; }
                @Override public String getColumnName(int col) { return columns[col]; }
                @Override public Object getValueAt(int row, int col) { return cells.apply(rows.get(row))[col]; }
                @Override public Class<?> getColumnClass(int col) {
                    for (int row = 0; row < rows.size(); row++) {
                        Object value = getValueAt(row, col);
                        if (value != null) return value.getClass();
                    }
                    return Object.class;
                }
            });
            table.setAutoCreateRowSorter(true);
            table.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
            table.setFillsViewportHeight(true);
            table.setRowHeight(24);
            table.getTableHeader().setReorderingAllowed(false);
            table.getColumnModel().getColumn(0).setMaxWidth(58);
            add(actions, BorderLayout.NORTH);
            add(new JScrollPane(table), BorderLayout.CENTER);
        }

        void replace(List<T> data) {
            table.clearSelection();
            rows = data;
            ((AbstractTableModel) table.getModel()).fireTableDataChanged();
        }

        T selected() {
            int row = table.getSelectedRow();
            return row < 0 ? null : rows.get(table.convertRowIndexToModel(row));
        }

        void onSelection(Runnable update) {
            table.getSelectionModel().addListSelectionListener(e -> update.run());
            update.run();
        }
    }
}
