// <kg-sky azimuth="-60" elevation="25">: the polarised sky a desert ant steers by, one Rayleigh scattering on a fisheye disc.
(() => {
  'use strict';

  const SVG = 'http://www.w3.org/2000/svg';
  const ZENITH_TO_RIM = Math.PI / 2;
  // The sun stays this far inside the disc, so its glow is always whole.
  const SUN_RIM = 0.9;

  // The direction an equidistant fisheye shows at (x, y) of the unit disc, z up: the rim is the horizon.
  const direction = (x, y) => {
    const r = Math.hypot(x, y);
    const scale = r ? Math.sin(r * ZENITH_TO_RIM) / r : ZENITH_TO_RIM;
    return [x * scale, y * scale, Math.cos(r * ZENITH_TO_RIM)];
  };

  // One bar per cell along the e-vector, as long as the light is polarised there: nothing at the sun, most 90 degrees away.
  const bars = (sunX, sunY, cell) => {
    const [sx, sy, sz] = direction(sunX, sunY);
    const cells = Math.ceil(1 / cell);
    let path = '';
    for (let i = -cells; i < cells; i++) {
      for (let j = -cells; j < cells; j++) {
        const x = (i + 0.5) * cell;
        const y = (j + 0.5) * cell;
        const r = Math.hypot(x, y);
        if (r > 1 - cell * 0.6) continue;
        const [px, py, pz] = direction(x, y);
        const cos = px * sx + py * sy + pz * sz;
        const polarised = (1 - cos * cos) / (1 + cos * cos);
        // The e-vector stands on the plane through this point and the sun; its radial and azimuthal parts, as the disc shows them.
        const [ux, uy] = [x / r, y / r];
        const sin = Math.hypot(px, py);
        const radial = (sx * uy - sy * ux) / ZENITH_TO_RIM;
        const azimuthal = ((sx * ux + sy * uy) * pz - sz * sin) * (r / sin);
        const dx = radial * ux - azimuthal * uy;
        const dy = radial * uy + azimuthal * ux;
        const scale = (0.42 * cell * polarised) / (Math.hypot(dx, dy) || 1);
        path += `M${(x - dx * scale).toFixed(3)} ${(y - dy * scale).toFixed(3)}L${(x + dx * scale).toFixed(3)} ${(y + dy * scale).toFixed(3)}`;
      }
    }
    return path;
  };

  class SkyCompass extends HTMLElement {
    static observedAttributes = ['azimuth', 'elevation'];

    #path = document.createElementNS(SVG, 'path');
    #sun = null;
    #pointer = null;
    #frame = 0;
    #listeners = null;

    connectedCallback() {
      this.setAttribute('aria-hidden', 'true');
      if (!this.firstChild) {
        const svg = document.createElementNS(SVG, 'svg');
        svg.setAttribute('viewBox', '-1 -1 2 2');
        svg.append(this.#path);
        this.append(svg);
      }
      this.#listeners = new AbortController();
      const { signal } = this.#listeners;
      const resize = new ResizeObserver(() => this.#draw());
      resize.observe(this);
      signal.addEventListener('abort', () => resize.disconnect());
      // Inside a [data-sky-area] the sun follows the mouse; a finger scrolls the page instead.
      const area = this.closest('[data-sky-area]');
      area?.addEventListener('pointermove', (event) => {
        if (event.pointerType === 'touch') return;
        const box = this.getBoundingClientRect();
        this.#pointer = [((event.clientX - box.left) / box.width) * 2 - 1, ((event.clientY - box.top) / box.height) * 2 - 1];
        this.#move();
      }, { signal });
      area?.addEventListener('pointerleave', () => {
        this.#pointer = null;
        this.#move();
      }, { signal });
    }

    disconnectedCallback() {
      this.#listeners.abort();
      cancelAnimationFrame(this.#frame);
      this.#frame = 0;
    }

    attributeChangedCallback() {
      if (this.isConnected) this.#move();
    }

    // Where the sun should stand: at the pointer, else at the attributes' azimuth (clockwise from the top) and elevation.
    get #target() {
      let [x, y] = this.#pointer ?? [0, 0];
      if (!this.#pointer) {
        const azimuth = (Number(this.getAttribute('azimuth')) * Math.PI) / 180;
        const r = 1 - Number(this.getAttribute('elevation') ?? 30) / 90;
        [x, y] = [r * Math.sin(azimuth), -r * Math.cos(azimuth)];
      }
      const r = Math.hypot(x, y);
      return r > SUN_RIM ? [(x / r) * SUN_RIM, (y / r) * SUN_RIM] : [x, y];
    }

    // Glides to the target, or jumps there for a visitor who asked for less motion.
    #move() {
      if (this.#frame) return;
      const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
      const step = () => {
        const target = this.#target;
        const [dx, dy] = [target[0] - this.#sun[0], target[1] - this.#sun[1]];
        const there = still || Math.hypot(dx, dy) < 0.004;
        this.#sun = there ? target : [this.#sun[0] + dx * 0.16, this.#sun[1] + dy * 0.16];
        this.#draw();
        this.#frame = there ? 0 : requestAnimationFrame(step);
      };
      this.#sun ??= this.#target;
      this.#frame = requestAnimationFrame(step);
    }

    #draw() {
      const radius = this.clientWidth / 2;
      if (!radius) return;
      this.#sun ??= this.#target;
      const [x, y] = this.#sun;
      // About 12 px a cell, so a small disc gets fewer bars, not thinner ones; whole cells, so no bar stands alone at the rim.
      const cell = 1 / Math.min(12, Math.max(5, Math.round(radius / 12)));
      this.#path.setAttribute('d', bars(x, y, cell));
      this.#path.setAttribute('stroke-width', (cell * 0.16).toFixed(4));
      this.style.setProperty('--sun-x', `${50 + 50 * x}%`);
      this.style.setProperty('--sun-y', `${50 + 50 * y}%`);
    }
  }

  customElements.define('kg-sky', SkyCompass);
})();
