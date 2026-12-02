# System specs assert what a user sees

Select by what the user sees, never by CSS class or DOM structure:

- Click targets and form fields by their visible text or label: `click_on "Yes, I'm Sure"`, `fill_in 'Name', with: 'Bob'`. A field without a label uses its name attribute: `fill_in 'user[name]', with: 'Bob'`.
- Scope to one part of the page with a `data-testid` from `dom_id`, and select it with the `data_test` helper:

  ```slim
  tr data-testid=dom_id(widget)
    td = link_to 'Edit', edit_widget_path(widget)
  ```

  ```ruby
  within(data_test(widget)) { click_on 'Edit' }
  ```

End every interaction with an assertion on its visible result. For a create, update or destroy, that's usually the flash message: `expect(page).to have_content 'Successfully Created Widget'`.
