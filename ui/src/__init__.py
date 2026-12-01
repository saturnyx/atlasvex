"""UI code lives here. Rust imports this package (root/ui/) and calls run()."""

# This is a temporary testing script that will be removed in the future
import tkinter as tk
from tkinter import ttk


def run():
    root = tk.Tk()
    root.title("Hello from PyO3")
    root.geometry("320x160")

    label = ttk.Label(root, text="Click the button!")
    label.pack(pady=20)

    count = {"n": 0}

    def on_click():
        count["n"] += 1
        label.config(text=f"Clicked {count['n']} time(s)")

    ttk.Button(root, text="Click me", command=on_click).pack()

    root.mainloop()  # blocks until the window is closed
