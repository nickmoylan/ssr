// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "preline"
import "./controllers"

const autoInitPreline = () => {
  window.HSStaticMethods?.autoInit()
}

document.addEventListener("turbo:load", autoInitPreline)
document.addEventListener("DOMContentLoaded", autoInitPreline)
