# Screen readers read out the elements a box's aria-describedby points to. simple_form
# doesn't add that, so this gives each hint and error an id and lists them on the box.
module DescribedBy
  def described_by(_wrapper_options = nil)
    shown = []
    shown << :hint if has_hint?
    shown << :error if has_errors?
    return if shown.empty?

    ids = shown.map do |part|
      id = @builder.field_id(attribute_name, part)
      options[:"#{part}_html"] = { id: id }
      id
    end
    input_html_options[:"aria-describedby"] = ids.join(" ")
    nil # Anything returned here would be printed on the page.
  end
end

SimpleForm.include_component(DescribedBy)

SimpleForm.setup do |config|
  config.wrappers :default do |b|
    b.use :html5
    b.use :placeholder
    b.use :maxlength # These two copy the length limits from the model to the box.
    b.use :minlength
    b.use :described_by # Must come before :input, or the box is drawn without it.
    b.use :label, class: "form-label"
    b.use :input, class: "form-control", error_class: "is-invalid"
    b.use :hint, wrap_with: { tag: :div, class: "hint" }
    b.use :error, wrap_with: { tag: :div, class: "error" }
  end

  config.button_class = "btn"
  config.error_notification_class = "alert alert-danger"
  # Lets the browser stop a form with an empty required box, the same in development and on the live site.
  config.browser_validations = true
end
