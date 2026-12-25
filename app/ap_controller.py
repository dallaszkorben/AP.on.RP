#!/usr/bin/env python3
"""
GREEN-BEAN AP Desktop Controller (tkinter GUI)
Runs locally on RP - uses sudo commands directly (no SSH)
"""

import tkinter as tk
from tkinter import ttk, messagebox
import subprocess
import threading
import json
import os


class APController:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("AP Controller")
        self.root.geometry("600x700")
        self.root.resizable(True, True)
        
        self.config_file = '/tmp/ap_config.json'
        self.current_ssid = "GREEN-BEAN"
        self.current_password = "12345678"
        
        # Create canvas with scrollbar for small monitors
        canvas = tk.Canvas(self.root, highlightthickness=0)
        scrollbar = ttk.Scrollbar(self.root, orient="vertical", command=canvas.yview)
        scrollable_frame = ttk.Frame(canvas)
        
        scrollable_frame.bind(
            "<Configure>",
            lambda e: canvas.configure(scrollregion=canvas.bbox("all"))
        )
        
        canvas.create_window((0, 0), window=scrollable_frame, anchor="nw")
        canvas.configure(yscrollcommand=scrollbar.set)
        
        # Pack canvas and scrollbar
        canvas.pack(side="left", fill="both", expand=True)
        scrollbar.pack(side="right", fill="y")
        
        # Enable mouse wheel scrolling
        def _on_mousewheel(event):
            canvas.yview_scroll(int(-1*(event.delta/120)), "units")
        
        canvas.bind_all("<MouseWheel>", _on_mousewheel)
        canvas.bind_all("<Button-4>", lambda e: canvas.yview_scroll(-1, "units"))
        canvas.bind_all("<Button-5>", lambda e: canvas.yview_scroll(1, "units"))
        
        # Main frame with scrolling
        main_frame = ttk.Frame(scrollable_frame, padding="15")
        main_frame.pack(fill="both", expand=True)
        
        # Title
        title = tk.Label(main_frame, text="📶 Access Point", font=("Arial", 24, "bold"))
        title.pack(pady=(0, 5))
        
        subtitle = ttk.Label(main_frame, text="Controller", font=("Arial", 10), foreground="gray")
        subtitle.pack(pady=(0, 15))
        
        # Status label
        self.status_label = tk.Label(main_frame, text="Mode: Loading...", font=("Arial", 12, "bold"), fg="blue")
        self.status_label.pack(pady=5)
        
        # Separator
        ttk.Separator(main_frame, orient="horizontal").pack(fill="x", pady=10)
        
        # AP Control Section
        control_section = ttk.LabelFrame(main_frame, text="WiFi Mode Control", padding="10")
        control_section.pack(fill="x", pady=5)
        
        button_frame = ttk.Frame(control_section)
        button_frame.pack(fill="x")
        
        self.stop_btn = tk.Button(
            button_frame,
            text="CLIENT MODE",
            bg="#ef5350",
            fg="white",
            font=("Arial", 11, "bold"),
            state="disabled",
            command=self.stop_ap,
            padx=15,
            pady=8
        )
        self.stop_btn.pack(side="left", fill="both", expand=True, padx=3)
        
        self.start_btn = tk.Button(
            button_frame,
            text="AP MODE",
            bg="#66bb6a",
            fg="white",
            font=("Arial", 11, "bold"),
            state="disabled",
            command=self.start_ap,
            padx=15,
            pady=8
        )
        self.start_btn.pack(side="left", fill="both", expand=True, padx=3)
        
        # Status info section
        info_section = ttk.LabelFrame(main_frame, text="Network Status", padding="10")
        info_section.pack(fill="x", pady=5)
        
        ttk.Label(info_section, text="wlan0 IP:", font=("Arial", 9, "bold")).pack(anchor="w")
        self.ip_label = ttk.Label(info_section, text="192.168.4.1", font=("Arial", 9))
        self.ip_label.pack(anchor="w", padx=(10, 0))
        
        ttk.Label(info_section, text="Current SSID:", font=("Arial", 9, "bold")).pack(anchor="w", pady=(8, 0))
        self.ssid_display = ttk.Label(info_section, text="GREEN-BEAN", font=("Arial", 9))
        self.ssid_display.pack(anchor="w", padx=(10, 0))
        
        # AP Settings Section
        settings_section = ttk.LabelFrame(main_frame, text="AP Configuration", padding="10")
        settings_section.pack(fill="x", pady=5)
        
        # SSID Input
        ttk.Label(settings_section, text="Network Name (SSID):", font=("Arial", 9, "bold")).pack(anchor="w")
        self.ssid_input = ttk.Entry(settings_section, width=40, font=("Arial", 10))
        self.ssid_input.pack(fill="x", pady=(0, 2))
        ttk.Label(settings_section, text="1-32 characters", font=("Arial", 8), foreground="gray").pack(anchor="w", padx=(10, 0))
        
        # Password Input
        ttk.Label(settings_section, text="Password:", font=("Arial", 9, "bold")).pack(anchor="w", pady=(10, 0))
        self.password_input = ttk.Entry(settings_section, width=40, font=("Arial", 10), show="•")
        self.password_input.pack(fill="x", pady=(0, 2))
        ttk.Label(settings_section, text="8-63 characters, WPA2", font=("Arial", 8), foreground="gray").pack(anchor="w", padx=(10, 0))
        
        # Show Password Checkbox
        self.show_password_var = tk.BooleanVar()
        show_pwd_check = ttk.Checkbutton(
            settings_section, 
            text="Show Password", 
            variable=self.show_password_var,
            command=self.toggle_password_visibility
        )
        show_pwd_check.pack(anchor="w", pady=(5, 0), fill="x", padx=(10, 0))
        
        # Action Buttons
        action_frame = ttk.Frame(settings_section)
        action_frame.pack(fill="x", pady=(10, 0))
        
        save_btn = tk.Button(
            action_frame,
            text="Save Settings",
            bg="#667eea",
            fg="white",
            font=("Arial", 10, "bold"),
            command=self.save_settings,
            padx=10,
            pady=6
        )
        save_btn.pack(side="left", fill="both", expand=True, padx=(0, 5))
        
        reset_btn = tk.Button(
            action_frame,
            text="Reset to Defaults",
            bg="#f0f0f0",
            fg="#333",
            font=("Arial", 10, "bold"),
            command=self.reset_to_defaults,
            padx=10,
            pady=6
        )
        reset_btn.pack(side="left", fill="both", expand=True)
        
        # Message label
        self.message_label = tk.Label(main_frame, text="", font=("Arial", 9), fg="green")
        self.message_label.pack(pady=10)
        
        # Initial load
        self.load_config()
        # Set default state (assume stopped) so buttons are active while loading
        self._update_status_ui(False)
        # Then check actual status in background
        self.refresh_status()
    
    def toggle_password_visibility(self):
        """Toggle password visibility"""
        if self.show_password_var.get():
            self.password_input.config(show="")
        else:
            self.password_input.config(show="•")
    
    def load_config(self):
        """Load current AP config"""
        try:
            if os.path.exists(self.config_file):
                with open(self.config_file, 'r') as f:
                    config = json.load(f)
                    self.current_ssid = config.get('ssid', 'GREEN-BEAN')
                    self.current_password = config.get('password', '12345678')
        except:
            pass
        
        self.ssid_input.delete(0, tk.END)
        self.ssid_input.insert(0, self.current_ssid)
        self.password_input.delete(0, tk.END)
        self.password_input.insert(0, self.current_password)
        self.ssid_display.config(text=self.current_ssid)
    
    def run_cmd(self, cmd):
        """Run command and return success status"""
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
            return result.returncode == 0, result.stdout.strip(), result.stderr.strip()
        except subprocess.TimeoutExpired:
            return False, "", "Command timeout"
        except Exception as e:
            return False, "", str(e)
    
    def save_settings(self):
        """Save SSID and password"""
        ssid = self.ssid_input.get().strip()
        password = self.password_input.get().strip()
        
        # Validation
        if not ssid or len(ssid) < 1 or len(ssid) > 32:
            self.show_message("✗ SSID must be 1-32 characters", "error")
            return
        
        if not password or len(password) < 8 or len(password) > 63:
            self.show_message("✗ Password must be 8-63 characters", "error")
            return
        
        self.show_message("Updating settings...", "info")
        
        def do_update():
            # Update hostapd.conf
            config_content = f"""interface=wlan0
driver=nl80211
ssid={ssid}
hw_mode=g
channel=6
wmm_enabled=1
auth_algs=1
wpa=2
wpa_passphrase={password}
wpa_key_mgmt=WPA-PSK
wpa_pairwise=CCMP
wpa_group_rekey=86400
ieee80211n=1
ht_capab=[SHORT-GI-20][SHORT-GI-40][HT40+][HT40-]
country_code=SE
"""
            
            # Write to temp file
            with open('/tmp/hostapd.conf.new', 'w') as f:
                f.write(config_content)
            
            # Copy with sudo
            success, _, err = self.run_cmd("sudo cp /tmp/hostapd.conf.new /etc/hostapd/hostapd.conf")
            if not success:
                self.root.after(0, lambda: self.show_message(f"✗ Config save failed: {err}", "error"))
                return
            
            # Restart hostapd
            success, _, err = self.run_cmd("sudo systemctl restart hostapd")
            if not success:
                self.root.after(0, lambda: self.show_message(f"✗ Restart failed: {err}", "error"))
                return
            
            # Save to config file
            try:
                with open(self.config_file, 'w') as f:
                    json.dump({'ssid': ssid, 'password': password}, f)
            except:
                pass
            
            self.root.after(0, lambda: self.show_message("✓ Settings saved successfully", "success"))
            self.root.after(1000, self.load_config)
            self.root.after(1000, self.refresh_status)
        
        thread = threading.Thread(target=do_update)
        thread.daemon = True
        thread.start()
    
    def reset_to_defaults(self):
        """Reset to default SSID and password"""
        if messagebox.askyesno("Confirm", "Reset to defaults (GREEN-BEAN / 12345678)?"):
            self.ssid_input.delete(0, tk.END)
            self.ssid_input.insert(0, "GREEN-BEAN")
            self.password_input.delete(0, tk.END)
            self.password_input.insert(0, "12345678")
            self.save_settings()
    
    def stop_ap(self):
        """Stop AP and switch to client mode"""
        self.stop_btn.config(state="disabled")
        self.start_btn.config(state="disabled")
        self.status_label.config(text="Mode: Switching to Client...", fg="orange")
        
        def do_stop():
            self.run_cmd("sudo systemctl stop hostapd")
            self.root.after(0, self.refresh_status)
        
        thread = threading.Thread(target=do_stop, daemon=True)
        thread.start()
    
    def start_ap(self):
        """Start AP mode and broadcast GREEN-BEAN"""
        self.stop_btn.config(state="disabled")
        self.start_btn.config(state="disabled")
        self.status_label.config(text="Mode: Starting AP...", fg="orange")
        
        def do_start():
            self.run_cmd("sudo iw dev wlan0 set power_save off")
            self.run_cmd("sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0")
            self.run_cmd("sudo systemctl start hostapd")
            self.root.after(0, self.refresh_status)
        
        thread = threading.Thread(target=do_start, daemon=True)
        thread.start()
    
    def refresh_status(self):
        """Refresh AP status"""
        def check_status():
            try:
                success, rc_out, _ = self.run_cmd("sudo systemctl is-active hostapd")
                is_running = success or rc_out.strip() == "active"
            except:
                # If status check fails, assume stopped and enable buttons
                is_running = False
            
            self.root.after(0, lambda: self._update_status_ui(is_running))
        
        thread = threading.Thread(target=check_status, daemon=True)
        thread.start()
    
    def _update_status_ui(self, is_running):
        """Update status UI"""
        if is_running:
            self.status_label.config(text="Mode: 📡 AP (Broadcasting GREEN-BEAN)", fg="green")
            self.stop_btn.config(state="normal")
            self.start_btn.config(state="disabled")
        else:
            self.status_label.config(text="Mode: 🌐 Client (Disabled)", fg="orange")
            self.stop_btn.config(state="disabled")
            self.start_btn.config(state="normal")
    
    def show_message(self, text, msg_type="info"):
        """Show temporary message"""
        if msg_type == "error":
            self.message_label.config(text=text, foreground="red")
        elif msg_type == "success":
            self.message_label.config(text=text, foreground="green")
        else:
            self.message_label.config(text=text, foreground="blue")
        
        # Auto-clear after 5 seconds
        self.root.after(5000, lambda: self.message_label.config(text=""))
    
    def run(self):
        self.root.mainloop()


if __name__ == "__main__":
    app = APController()
    app.run()
