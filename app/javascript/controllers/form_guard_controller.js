import { Controller } from "@hotwired/stimulus"

// Proteções de formulário:
// 1) Avisa antes de sair (link, Cancelar, fechar a aba) quando há alterações não salvas, e só nesse caso.
// 2) Tira o erro de um campo assim que ele passa a ser válido (mensagem, borda vermelha e item do resumo).
// Uso: form_with ..., html: { data: { controller: "form-guard" } }
export default class extends Controller {
  static values = { mensagem: { type: String, default: "Há alterações não salvas. Sair sem salvar?" } }

  connect() {
    this.inicial = this.serializar()
    this.enviando = false
    // Formulário reexibido com erros: o que foi digitado ainda não está salvo.
    this.comErros = this.element.querySelector("[aria-invalid='true'], [data-aviso-duplicada]") !== null

    this.aoSair = this.aoSair.bind(this)
    this.aoNavegar = this.aoNavegar.bind(this)
    this.aoEnviar = () => { this.enviando = true }
    this.aoDigitar = this.limparErro.bind(this)

    window.addEventListener("beforeunload", this.aoSair)
    document.addEventListener("turbo:before-visit", this.aoNavegar)
    this.element.addEventListener("submit", this.aoEnviar)
    this.element.addEventListener("input", this.aoDigitar)
  }

  disconnect() {
    window.removeEventListener("beforeunload", this.aoSair)
    document.removeEventListener("turbo:before-visit", this.aoNavegar)
    this.element.removeEventListener("submit", this.aoEnviar)
    this.element.removeEventListener("input", this.aoDigitar)
  }

  get alterado() {
    return !this.enviando && (this.comErros || this.serializar() !== this.inicial)
  }

  serializar() {
    const ignorados = ["authenticity_token", "_method"]
    return JSON.stringify([...new FormData(this.element).entries()].filter(([nome]) => !ignorados.includes(nome)))
  }

  aoSair(event) {
    if (!this.alterado) return
    event.preventDefault()
    event.returnValue = ""
  }

  aoNavegar(event) {
    if (!this.alterado) return
    if (!window.confirm(this.mensagemValue)) {
      event.preventDefault()
      window.appPageLoading?.hide() // o "Carregando…" pode já ter aparecido
    }
  }

  limparErro(event) {
    const campo = event.target
    if (campo.getAttribute("aria-invalid") !== "true" || !campo.dataset.classeNormal) return
    if (campo.value === "" || !campo.checkValidity()) return

    campo.removeAttribute("aria-invalid")
    campo.className = campo.dataset.classeNormal

    const restantes = (campo.getAttribute("aria-describedby") || "").split(" ").filter(Boolean).filter((id) => {
      const el = document.getElementById(id)
      if (!el) return true
      if (el.dataset.erro !== undefined) { el.remove(); return false }
      if (el.dataset.erroGrupo !== undefined) {
        // Mensagem compartilhada (ex.: dia/mês/ano): só some quando nenhum campo do grupo continua inválido.
        const outroInvalido = this.element.querySelector(`[aria-invalid='true'][aria-describedby~='${id}']`)
        if (!outroInvalido) el.remove()
        return false
      }
      return true
    })
    if (restantes.length) campo.setAttribute("aria-describedby", restantes.join(" "))
    else campo.removeAttribute("aria-describedby")

    this.tirarDoResumo(campo.id)
  }

  tirarDoResumo(id) {
    const resumo = this.element.querySelector("[data-resumo-erros]")
    if (!resumo || !id) return

    resumo.querySelector(`a[href="#${id}"]`)?.closest("li")?.remove()
    if (!resumo.querySelector("li")) resumo.remove()
  }
}
