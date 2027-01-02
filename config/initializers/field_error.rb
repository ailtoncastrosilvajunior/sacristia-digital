# frozen_string_literal: true

# O Rails embrulha campo e rótulo com erro em <div class="field_with_errors">, o que quebra grades e flex
# dos formulários. Aqui o erro é mostrado por ui_campo (borda, aria-invalid e mensagem), então o HTML fica como está.
ActiveSupport.on_load(:action_view) do
  self.field_error_proc = proc { |html_tag, _instance| html_tag }
end
