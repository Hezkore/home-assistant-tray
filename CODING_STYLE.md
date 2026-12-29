# Coding style

- Indent with tabs, also on empty lines. Python uses 4 spaces.
- Names say what a thing is: nouns for data, verbs for functions, questions for booleans.
- A function does one job.
- Give each value a name in the type or function that uses it.
- `connection/`, `devices/` and `assist/` in `src/contents/ui/` know the home and draw nothing. The other files there draw.
- Use the widgets of Plasma and Kirigami as they are. Colors, fonts and spacing come from the user's theme.
- Put every text that a person sees in `i18n()`. After you change a text, run `./translate.sh`, and translate the new texts in `./translations/`. To add a language, such as French, run `./translate.sh fr`.
- In QML, write the types of a function's parameters and result.
- The Python scripts use only Python's standard library and print one JSON answer.
- Never put a login on a command line, in a log or in the widget's settings.
- Write a comment only for a reason that the code cannot show.
- Handle every error, or pass it on.
