import { Controller } from "@hotwired/stimulus"

// Seleção de recibos de espórtulas para o PDF.
// Filtros (data de pagamento e recebedor) escondem linhas; só as visíveis ficam marcadas,
// então o PDF sai exatamente com o que está na tela.
export default class extends Controller {
  static targets = ["item", "linha", "grupo", "contador", "botao", "dataInicio", "dataFim", "recebedor", "vazio", "todos"]

  connect() {
    this.filtrar()
  }

  filtrar() {
    const inicio = this.hasDataInicioTarget ? this.dataInicioTarget.value : ""
    const fim = this.hasDataFimTarget ? this.dataFimTarget.value : ""
    const recebedor = this.hasRecebedorTarget ? this.recebedorTarget.value : ""

    this.linhaTargets.forEach((li) => {
      const data = li.dataset.data || ""
      const visivel =
        (!inicio || (data && data >= inicio)) &&
        (!fim || (data && data <= fim)) &&
        (!recebedor || li.dataset.recebedor === recebedor)
      li.hidden = !visivel
      const cb = li.querySelector("input[type=checkbox]")
      if (cb) cb.checked = visivel
    })

    let total = 0
    this.grupoTargets.forEach((g) => {
      const n = g.querySelectorAll("li:not([hidden])").length
      total += n
      g.hidden = n === 0
      const contagem = g.querySelector("[data-contagem]")
      if (contagem) contagem.textContent = n
    })
    if (this.hasVazioTarget) this.vazioTarget.hidden = total > 0 || this.linhaTargets.length === 0
    this.atualizar()
  }

  // Volta ao padrão: mês inteiro da competência, todos os recebedores.
  limpar() {
    if (this.hasDataInicioTarget) this.dataInicioTarget.value = this.dataInicioTarget.dataset.padrao || ""
    if (this.hasDataFimTarget) this.dataFimTarget.value = this.dataFimTarget.dataset.padrao || ""
    if (this.hasRecebedorTarget) this.recebedorTarget.value = ""
    this.filtrar()
  }

  // Checkbox mestre: marca/desmarca os visíveis (os escondidos pelo filtro ficam sempre desmarcados).
  alternarTodos() {
    const marcar = this.todosTarget.checked
    this.visiveis().forEach((el) => { el.checked = marcar })
    this.atualizar()
  }

  atualizar() {
    const n = this.itemTargets.filter((el) => el.checked).length
    if (this.hasContadorTarget) this.contadorTarget.textContent = `${n} selecionado${n === 1 ? "" : "s"}`
    if (this.hasBotaoTarget) this.botaoTarget.disabled = n === 0
    if (this.hasTodosTarget) {
      const visiveis = this.visiveis().length
      this.todosTarget.checked = visiveis > 0 && n === visiveis
      this.todosTarget.indeterminate = n > 0 && n < visiveis
      this.todosTarget.disabled = visiveis === 0
    }
  }

  // Gera o PDF via fetch para mostrar o "Carregando…" padrão enquanto o Chrome renderiza.
  // Pronto o PDF, abre numa aba nova; se o navegador bloquear a aba, baixa o arquivo.
  async gerar(event) {
    event.preventDefault()
    const form = this.element
    const url = `${form.action}?${new URLSearchParams(new FormData(form))}`
    window.appPageLoading?.show()
    try {
      const resp = await fetch(url, { headers: { Accept: "application/pdf" }, credentials: "same-origin" })
      const tipo = resp.headers.get("Content-Type") || ""
      if (!resp.ok || !tipo.includes("application/pdf")) throw new Error("resposta inválida")

      const pdfUrl = URL.createObjectURL(await resp.blob())
      if (!window.open(pdfUrl, "_blank")) {
        const link = document.createElement("a")
        link.href = pdfUrl
        link.download = this.nomeArquivo(resp) || "recibos-esportulas.pdf"
        document.body.appendChild(link)
        link.click()
        link.remove()
      }
      setTimeout(() => URL.revokeObjectURL(pdfUrl), 60_000)
    } catch (e) {
      alert("Não foi possível gerar o PDF dos recibos. Tente novamente.")
    } finally {
      window.appPageLoading?.hide()
    }
  }

  nomeArquivo(resp) {
    const cd = resp.headers.get("Content-Disposition") || ""
    return cd.match(/filename="([^"]+)"/)?.[1]
  }

  visiveis() {
    return this.itemTargets.filter((el) => !el.closest("li")?.hidden)
  }
}
