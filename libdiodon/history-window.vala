/*
 * Diodon - GTK+ clipboard manager.
 * Copyright (C) 2010-2014 Diodon Team <diodon-team@lists.launchpad.net>
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published
 * by the Free Software Foundation, either version 2 of the License, or (at
 * your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

namespace Diodon
{
    private enum HistoryAction
    {
        ITEM,
        STATIC,
        CLEAR,
        PREFERENCES,
        QUIT
    }

    private class HistoryRow : Gtk.ListBoxRow
    {
        public HistoryAction action;
        public string? checksum = null;
        public Gtk.MenuItem? static_menu_item = null;
    }

    /**
     * Simple top-level window showing clipboard history in a Gtk.ListBox.
     * This is a first experiment to verify keyboard focus on Wayland sessions.
     */
    class HistoryWindow : Gtk.Window
    {
        private Controller controller;
        private Gtk.ListBox list_box;
        private Gtk.ScrolledWindow scrolled_window;
        private int row_count = 0;

        public HistoryWindow(Controller controller, List<IClipboardItem> items,
            List<Gtk.MenuItem>? static_menu_items, bool privacy_mode, string? error = null)
        {
            Object(title: _("Diodon History"));

            this.controller = controller;
            set_default_size(420, 480);
            set_position(Gtk.WindowPosition.CENTER);

            list_box = new Gtk.ListBox();
            list_box.set_selection_mode(Gtk.SelectionMode.SINGLE);
            list_box.set_activate_on_single_click(true);
            list_box.row_activated.connect(on_row_activated);
            list_box.key_press_event.connect(on_key_pressed);
            key_press_event.connect(on_key_pressed);

            scrolled_window = new Gtk.ScrolledWindow(null, null);
            scrolled_window.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC);
            scrolled_window.add(list_box);
            add(scrolled_window);

            if(error != null) {
                add_message_row(wrap_label(error));
            } else if(items.length() <= 0) {
                add_message_row(_("<Empty>"));
            }

            if(privacy_mode) {
                add_message_row(_("Privacy mode is enabled. No new items will be added to history!"));
            }

            foreach(IClipboardItem item in items) {
                append_clipboard_item(item);
            }

            if(static_menu_items != null) {
                foreach(Gtk.MenuItem menu_item in static_menu_items) {
                    string? label = menu_item.get_label();
                    if(label != null) {
                        add_action_row(label, HistoryAction.STATIC, null, menu_item);
                    }
                }
            }

            add_action_row(_("Clear"), HistoryAction.CLEAR);
            add_action_row(_("Preferences"), HistoryAction.PREFERENCES);
            add_action_row(_("Quit"), HistoryAction.QUIT);

            delete_event.connect(() => {
                hide();
                return true;
            });
        }

        private void append_clipboard_item(IClipboardItem item)
        {
            HistoryRow row = new HistoryRow();
            row.action = HistoryAction.ITEM;
            row.checksum = item.get_checksum();

            Gtk.Box box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8);
            box.set_margin_start(8);
            box.set_margin_end(8);
            box.set_margin_top(6);
            box.set_margin_bottom(6);

            Gtk.Image? image = item.get_image();
            if(image != null) {
                box.pack_start(image, false, false, 0);
            }

            Gtk.Label label = new Gtk.Label(wrap_label(item.get_label()));
            label.set_line_wrap(true);
            label.set_xalign(0.0f);
            box.pack_start(label, true, true, 0);

            row.add(box);
            list_box.add(row);
            row_count++;
        }

        private void add_message_row(string text)
        {
            Gtk.Label label = new Gtk.Label(text);
            label.set_line_wrap(true);
            label.set_xalign(0.0f);
            label.set_margin_start(8);
            label.set_margin_end(8);
            label.set_margin_top(6);
            label.set_margin_bottom(6);

            HistoryRow row = new HistoryRow();
            row.set_sensitive(false);
            row.add(label);
            list_box.add(row);
            row_count++;
        }

        private void add_action_row(string text, HistoryAction action,
            string? checksum = null, Gtk.MenuItem? menu_item = null)
        {
            Gtk.Label label = new Gtk.Label(text);
            label.set_line_wrap(true);
            label.set_xalign(0.0f);
            label.set_margin_start(8);
            label.set_margin_end(8);
            label.set_margin_top(6);
            label.set_margin_bottom(6);

            HistoryRow row = new HistoryRow();
            row.action = action;
            row.checksum = checksum;
            row.static_menu_item = menu_item;
            row.add(label);
            list_box.add(row);
            row_count++;
        }

        public void show_window()
        {
            show_all();
            Gtk.ListBoxRow? selected = list_box.get_selected_row();
            if(selected == null) {
                select_first();
            } else {
                scroll_to_row(selected);
            }
            present();
            list_box.grab_focus();
        }

        public void destroy_window()
        {
            destroy();
            dispose();
        }

        private void select_first()
        {
            for(int i = 0; i < row_count; i++) {
                Gtk.ListBoxRow? row = list_box.get_row_at_index(i);
                if(row != null && row.get_sensitive()) {
                    select_row(row);
                    return;
                }
            }
        }

        private void move_selection(int delta)
        {
            if(row_count <= 0) {
                return;
            }

            Gtk.ListBoxRow? selected = list_box.get_selected_row();
            int index = selected != null ? selected.get_index() : (delta > 0 ? -1 : row_count);

            for(int i = index + delta; i >= 0 && i < row_count; i += delta) {
                Gtk.ListBoxRow? row = list_box.get_row_at_index(i);
                if(row != null && row.get_sensitive()) {
                    select_row(row);
                    return;
                }
            }
        }

        private void select_row(Gtk.ListBoxRow row)
        {
            list_box.select_row(row);
            scroll_to_row(row);
        }

        private void scroll_to_row(Gtk.ListBoxRow row)
        {
            Gtk.Allocation allocation;
            row.get_allocation(out allocation);

            Gtk.Adjustment adjustment = scrolled_window.get_vadjustment();
            double value = adjustment.get_value();
            double page_size = adjustment.get_page_size();

            if(allocation.y < value) {
                adjustment.set_value(allocation.y);
            } else if(allocation.y + allocation.height > value + page_size) {
                adjustment.set_value(allocation.y + allocation.height - page_size);
            }
        }

        private void on_row_activated(Gtk.ListBoxRow row)
        {
            activate_row(row);
        }

        private void activate_row(Gtk.ListBoxRow row)
        {
            HistoryRow? history_row = row as HistoryRow;
            if(history_row == null) {
                return;
            }

            switch(history_row.action) {
                case HistoryAction.ITEM:
                    if(history_row.checksum != null) {
                        controller.select_item_by_checksum_with_callback.begin(
                            history_row.checksum,
                            () => { hide(); }
                        );
                    } else {
                        hide();
                    }
                    break;
                case HistoryAction.STATIC:
                    hide();
                    if(history_row.static_menu_item != null) {
                        history_row.static_menu_item.activate();
                    }
                    break;
                case HistoryAction.CLEAR:
                    hide();
                    controller.clear.begin();
                    break;
                case HistoryAction.PREFERENCES:
                    hide();
                    controller.show_preferences();
                    break;
                case HistoryAction.QUIT:
                    hide();
                    controller.quit();
                    break;
            }
        }

        private bool on_key_pressed(Gdk.EventKey event)
        {
            uint pressed_keyval = Gdk.keyval_to_lower(event.keyval);

            if(pressed_keyval == Gdk.Key.Escape) {
                hide();
                return true;
            }
            if(pressed_keyval == Gdk.Key.Return || pressed_keyval == Gdk.Key.KP_Enter) {
                Gtk.ListBoxRow? selected = list_box.get_selected_row();
                if(selected == null) {
                    select_first();
                    selected = list_box.get_selected_row();
                }
                if(selected != null) {
                    activate_row(selected);
                }
                return true;
            }
            if(pressed_keyval == Gdk.Key.Down || pressed_keyval == Gdk.keyval_from_name("j")) {
                move_selection(1);
                return true;
            }
            if(pressed_keyval == Gdk.Key.Up || pressed_keyval == Gdk.keyval_from_name("k")) {
                move_selection(-1);
                return true;
            }

            return false;
        }

        private string wrap_label(string label)
        {
            string _label = label.replace(": ", ":\n");
            _label.replace(". ", ".\n");
            return _label;
        }
    }
}
