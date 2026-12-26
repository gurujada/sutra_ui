defmodule SutraUI.Carousel do
  @moduledoc """
  A carousel component using scroll-snap for smooth navigation.

  This carousel uses native CSS scroll-snap for smooth, performant scrolling.
  Indicators provide navigation and show current position.

  ## Examples

      <.carousel id="image-carousel">
        <:item>
          <img src="/images/slide1.jpg" alt="Slide 1" />
        </:item>
        <:item>
          <img src="/images/slide2.jpg" alt="Slide 2" />
        </:item>
        <:item>
          <img src="/images/slide3.jpg" alt="Slide 3" />
        </:item>
      </.carousel>

      <.carousel id="card-carousel" show_indicators={false} gap="gap-4" loop>
        <:item>
          <div class="card">Card 1</div>
        </:item>
        <:item>
          <div class="card">Card 2</div>
        </:item>
      </.carousel>

      <.carousel id="sized-carousel" width="w-96" height="h-72">
        <:item>Slide 1</:item>
        <:item>Slide 2</:item>
      </.carousel>

      <.carousel id="product-carousel" item_class="w-full md:w-1/2 lg:w-1/3">
        <:item :for={product <- @products}>
          <.product_card product={product} />
        </:item>
      </.carousel>

  ## Accessibility

  - Uses semantic HTML structure with ARIA roles
  - `aria-live="polite"` announces slide changes to screen readers
  - Carousel items can be navigated via scroll
  - Indicators provide visual feedback for current position
  - Works with keyboard navigation (arrow keys when focused)
  - Each slide has `aria-roledescription="slide"` for clarity
  """

  use Phoenix.Component
  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a carousel component.
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the carousel")
  attr(:show_indicators, :boolean, default: true, doc: "Whether to show navigation indicators")
  attr(:show_arrows, :boolean, default: true, doc: "Whether to show prev/next arrow buttons")
  attr(:loop, :boolean, default: false, doc: "Whether to loop back to first slide after last")
  attr(:item_class, :any, default: nil, doc: "Additional CSS classes for each carousel item")

  attr(:gap, :string,
    default: nil,
    doc:
      "Tailwind gap class between items (e.g., 'gap-4'). CSS lengths ('1rem') are no longer accepted (they were an inline style): use a class, e.g. 'gap-[1rem]'"
  )

  attr(:width, :string,
    default: nil,
    doc: "Tailwind width class (e.g., 'w-96'); not a CSS length, like `gap`"
  )

  attr(:height, :string,
    default: nil,
    doc: "Tailwind height class (e.g., 'h-72'); not a CSS length, like `gap`"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes for the carousel container")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot :item, required: true, doc: "Carousel items" do
    attr(:class, :any, doc: "Additional CSS classes for this specific item")
  end

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def carousel(assigns) do
    item_count = length(assigns.item)
    assigns = assign(assigns, :item_count, item_count)

    ~H"""
    <div
      id={@id}
      class={["carousel", @width, @height, @class]}
      phx-hook=".Carousel"
      data-loop={to_string(@loop)}
      {@rest}
    >
      <div
        class={["carousel-viewport", @gap]}
        tabindex="0"
        role="region"
        aria-label={SutraUI.Labels.get(:carousel)}
        aria-roledescription="carousel"
      >
        <%= for {item, index} <- Enum.with_index(@item) do %>
          <div
            id={"#{@id}-item-#{index}"}
            data-carousel-item={index}
            class={["carousel-item", @item_class, item[:class]]}
            role="group"
            aria-roledescription="slide"
            aria-label={SutraUI.Labels.get(:slide, index: index + 1, count: @item_count)}
          >
            {render_slot([item])}
          </div>
        <% end %>
      </div>

      <button
        :if={@show_arrows && @item_count > 1}
        type="button"
        class="carousel-prev"
        aria-label={SutraUI.Labels.get(:previous_slide)}
        data-carousel-prev
        disabled={!@loop}
      >
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="24"
          height="24"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
          class="size-6"
          aria-hidden="true"
        >
          <path d="m15 18-6-6 6-6" />
        </svg>
      </button>

      <button
        :if={@show_arrows && @item_count > 1}
        type="button"
        class="carousel-next"
        aria-label={SutraUI.Labels.get(:next_slide)}
        data-carousel-next
      >
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="24"
          height="24"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
          class="size-6"
          aria-hidden="true"
        >
          <path d="m9 18 6-6-6-6" />
        </svg>
      </button>

      <div :if={@show_indicators && @item_count > 1} class="carousel-indicators" role="tablist">
        <%= for index <- 0..(@item_count - 1) do %>
          <button
            type="button"
            data-carousel-indicator={index}
            class={["carousel-indicator", index == 0 && "carousel-indicator-active"]}
            role="tab"
            aria-label={SutraUI.Labels.get(:go_to_slide, index: index + 1)}
            aria-selected={if index == 0, do: "true", else: "false"}
          />
        <% end %>
      </div>

      <div
        id={"#{@id}-live-region"}
        class="sr-only"
        aria-live="polite"
        aria-atomic="true"
        data-carousel-live-region
      >
        {SutraUI.Labels.get(:slide, index: 1, count: @item_count)}
      </div>
    </div>

    <script :type={ColocatedHook} name=".Carousel" runtime nonce={@nonce}>
      {
        mounted() {
          this.viewport = this.el.querySelector('.carousel-viewport');
          this.items = Array.from(this.el.querySelectorAll('[data-carousel-item]'));
          this.indicators = Array.from(this.el.querySelectorAll('[data-carousel-indicator]'));
          this.prevBtn = this.el.querySelector('[data-carousel-prev]');
          this.nextBtn = this.el.querySelector('[data-carousel-next]');
          this.liveRegion = this.el.querySelector('[data-carousel-live-region]');
          this.currentIndex = 0;
          this.loop = this.el.dataset.loop === 'true';
          this.indicatorHandlers = [];
          
          this.scrollHandler = () => {
            cancelAnimationFrame(this.frame);
            this.frame = requestAnimationFrame(() => this.sync());
            // On its way to a slide until the scrolling stops.
            clearTimeout(this.settle);
            this.settle = setTimeout(() => { this.goingTo = null; }, 150);
          };
          this.viewport.addEventListener('scroll', this.scrollHandler, { passive: true });
          this.resizeObserver = new ResizeObserver(this.scrollHandler);
          this.resizeObserver.observe(this.viewport);

          // Indicator clicks
          this.indicators.forEach((indicator, index) => {
            const handler = () => this.scrollToItem(index);
            this.indicatorHandlers.push({ indicator, handler });
            indicator.addEventListener('click', handler);
          });
          
          // Arrow button clicks
          this.prevHandler = () => this.prev();
          this.nextHandler = () => this.next();
          if (this.prevBtn) {
            this.prevBtn.addEventListener('click', this.prevHandler);
          }
          if (this.nextBtn) {
            this.nextBtn.addEventListener('click', this.nextHandler);
          }
          
          // Keyboard navigation
          this.keydownHandler = (e) => this.handleKeydown(e);
          this.viewport.addEventListener('keydown', this.keydownHandler);
          
          this.sync();
        },

        // A patch puts back the first slide's marks: work them out again.
        updated() {
          this.items = Array.from(this.el.querySelectorAll('[data-carousel-item]'));
          this.indicators = Array.from(this.el.querySelectorAll('[data-carousel-indicator]'));
          this.loop = this.el.dataset.loop === 'true';
          this.sync();
        },
        
        destroyed() {
          cancelAnimationFrame(this.frame);
          clearTimeout(this.settle);
          this.resizeObserver?.disconnect();
          this.viewport?.removeEventListener('scroll', this.scrollHandler);
          this.indicatorHandlers?.forEach(({ indicator, handler }) => {
            indicator.removeEventListener('click', handler);
          });
          this.indicatorHandlers = [];
          this.prevBtn?.removeEventListener('click', this.prevHandler);
          this.nextBtn?.removeEventListener('click', this.nextHandler);
          this.viewport?.removeEventListener('keydown', this.keydownHandler);
        },
        
        left(item) {
          return item.offsetLeft - this.items[0].offsetLeft;
        },

        // The current slide is the one at the left edge.
        sync() {
          if (this.items.length === 0) return;
          const at = this.viewport.scrollLeft;
          const distance = (item) => Math.abs(this.left(item) - at);
          const index = this.items.reduce((best, item, i) => (distance(item) < distance(this.items[best]) ? i : best), 0);
          const atEnd = at + this.viewport.clientWidth >= this.viewport.scrollWidth - 1;

          this.indicators.forEach((indicator, i) => {
            indicator.classList.toggle('carousel-indicator-active', i === index);
            indicator.setAttribute('aria-selected', String(i === index));
          });
          if (this.liveRegion && index !== this.currentIndex) {
            this.liveRegion.textContent = this.items[index].getAttribute('aria-label');
          }
          this.currentIndex = index;
          this.atEnd = atEnd;
          if (this.prevBtn) this.prevBtn.disabled = !this.loop && index === 0;
          if (this.nextBtn) this.nextBtn.disabled = !this.loop && atEnd;
        },

        scrollToItem(index) {
          const item = this.items[index];
          if (!item) return;
          this.goingTo = index;
          // Not scrollIntoView, which would move the page too.
          const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
          this.viewport.scrollTo({ left: this.left(item), behavior: calm ? 'auto' : 'smooth' });
        },

        // From the slide it is going to, so two quick presses are two slides.
        prev() {
          const from = this.goingTo ?? this.currentIndex;
          if (from > 0) this.scrollToItem(from - 1);
          else if (this.loop) this.scrollToItem(this.items.length - 1);
        },

        next() {
          const from = this.goingTo ?? this.currentIndex;
          if (!this.atEnd && from < this.items.length - 1) this.scrollToItem(from + 1);
          else if (this.loop) this.scrollToItem(0);
        },

        handleKeydown(e) {
          switch(e.key) {
            case 'ArrowLeft':
              e.preventDefault();
              this.prev();
              break;
            case 'ArrowRight':
              e.preventDefault();
              this.next();
              break;
            case 'Home':
              e.preventDefault();
              this.scrollToItem(0);
              break;
            case 'End':
              e.preventDefault();
              this.scrollToItem(this.items.length - 1);
              break;
          }
        }
      }
    </script>
    """
  end
end
