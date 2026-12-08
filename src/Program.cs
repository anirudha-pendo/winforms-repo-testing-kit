using System;
using System.Drawing;
using System.Windows.Forms;

namespace WinFormsDemo
{
    public class MainForm : Form
    {
        private readonly TextBox nameBox;
        private readonly ListBox taskList;
        private readonly CheckBox urgentCheck;
        private readonly ComboBox priorityCombo;
        private readonly ProgressBar progress;
        private readonly ToolStripStatusLabel statusLabel;
        private readonly DataGridView grid;

        public MainForm()
        {
            Text = "WinForms Test Bench";
            Size = new Size(760, 520);
            StartPosition = FormStartPosition.CenterScreen;

            var menu = new MenuStrip();
            var fileMenu = new ToolStripMenuItem("File");
            fileMenu.DropDownItems.Add("Clear tasks", null, (s, e) => ClearTasks());
            fileMenu.DropDownItems.Add("Exit", null, (s, e) => Close());
            var helpMenu = new ToolStripMenuItem("Help");
            helpMenu.DropDownItems.Add("About", null, (s, e) =>
                MessageBox.Show("WinForms running on Mono " + Environment.Version, "About",
                    MessageBoxButtons.OK, MessageBoxIcon.Information));
            menu.Items.Add(fileMenu);
            menu.Items.Add(helpMenu);
            MainMenuStrip = menu;

            var tabs = new TabControl { Dock = DockStyle.Fill };

            var tasksTab = new TabPage("Tasks");
            tasksTab.Controls.Add(new Label { Text = "Task", Location = new Point(16, 20), AutoSize = true });
            nameBox = new TextBox { Location = new Point(90, 16), Width = 260 };
            tasksTab.Controls.Add(nameBox);

            tasksTab.Controls.Add(new Label { Text = "Priority", Location = new Point(16, 56), AutoSize = true });
            priorityCombo = new ComboBox { Location = new Point(90, 52), Width = 120, DropDownStyle = ComboBoxStyle.DropDownList };
            priorityCombo.Items.AddRange(new object[] { "Low", "Medium", "High" });
            priorityCombo.SelectedIndex = 1;
            tasksTab.Controls.Add(priorityCombo);

            urgentCheck = new CheckBox { Text = "Urgent", Location = new Point(230, 52), AutoSize = true };
            tasksTab.Controls.Add(urgentCheck);

            var addButton = new Button { Text = "Add task", Location = new Point(370, 14), Width = 100 };
            addButton.Click += (s, e) => AddTask();
            tasksTab.Controls.Add(addButton);
            AcceptButton = addButton;

            var removeButton = new Button { Text = "Remove", Location = new Point(370, 50), Width = 100 };
            removeButton.Click += (s, e) => RemoveSelected();
            tasksTab.Controls.Add(removeButton);

            taskList = new ListBox { Location = new Point(16, 92), Size = new Size(454, 260) };
            tasksTab.Controls.Add(taskList);

            progress = new ProgressBar { Location = new Point(490, 92), Size = new Size(220, 24) };
            tasksTab.Controls.Add(progress);
            var runButton = new Button { Text = "Simulate work", Location = new Point(490, 126), Width = 220 };
            runButton.Click += (s, e) => SimulateWork(runButton);
            tasksTab.Controls.Add(runButton);

            var gridTab = new TabPage("Grid");
            grid = new DataGridView { Dock = DockStyle.Fill, AllowUserToAddRows = false, ReadOnly = true,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill };
            grid.Columns.Add("Task", "Task");
            grid.Columns.Add("Priority", "Priority");
            grid.Columns.Add("Urgent", "Urgent");
            gridTab.Controls.Add(grid);

            tabs.TabPages.Add(tasksTab);
            tabs.TabPages.Add(gridTab);

            var status = new StatusStrip();
            statusLabel = new ToolStripStatusLabel("Ready");
            status.Items.Add(statusLabel);

            Controls.Add(tabs);
            Controls.Add(status);
            Controls.Add(menu);
        }

        private void AddTask()
        {
            var name = nameBox.Text.Trim();
            if (name.Length == 0)
            {
                MessageBox.Show("Enter a task name first.", "Missing name", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            var priority = (string)priorityCombo.SelectedItem;
            var urgent = urgentCheck.Checked;
            taskList.Items.Add(string.Format("{0} [{1}]{2}", name, priority, urgent ? " !" : ""));
            grid.Rows.Add(name, priority, urgent ? "Yes" : "No");
            nameBox.Clear();
            urgentCheck.Checked = false;
            nameBox.Focus();
            statusLabel.Text = string.Format("{0} task(s)", taskList.Items.Count);
        }

        private void RemoveSelected()
        {
            var index = taskList.SelectedIndex;
            if (index < 0) return;
            taskList.Items.RemoveAt(index);
            grid.Rows.RemoveAt(index);
            statusLabel.Text = string.Format("{0} task(s)", taskList.Items.Count);
        }

        private void ClearTasks()
        {
            taskList.Items.Clear();
            grid.Rows.Clear();
            statusLabel.Text = "Cleared";
        }

        private void SimulateWork(Button button)
        {
            button.Enabled = false;
            progress.Value = 0;
            var timer = new Timer { Interval = 50 };
            timer.Tick += (s, e) =>
            {
                progress.Value = Math.Min(progress.Value + 2, 100);
                statusLabel.Text = string.Format("Working... {0}%", progress.Value);
                if (progress.Value >= 100)
                {
                    timer.Stop();
                    timer.Dispose();
                    button.Enabled = true;
                    statusLabel.Text = "Done";
                }
            };
            timer.Start();
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.Run(new MainForm());
        }
    }
}
