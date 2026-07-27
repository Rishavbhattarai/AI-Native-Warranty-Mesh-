import { createElement } from "lwc";
import ClaimLineItems from "c/claimLineItems";

describe("c-claim-line-items", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("starts with a single blank row when no initial items are provided", () => {
    const element = createElement("c-claim-line-items", { is: ClaimLineItems });
    document.body.appendChild(element);

    const rows = element.shadowRoot.querySelectorAll(".line-item-row");
    expect(rows).toHaveLength(1);
  });

  it("adds a new row when Add Line Item is clicked", () => {
    const element = createElement("c-claim-line-items", { is: ClaimLineItems });
    document.body.appendChild(element);

    const addButton = Array.from(
      element.shadowRoot.querySelectorAll("lightning-button")
    ).find((btn) => btn.label === "Add Line Item");
    addButton.click();

    return Promise.resolve().then(() => {
      const rows = element.shadowRoot.querySelectorAll(".line-item-row");
      expect(rows).toHaveLength(2);
    });
  });

  it("dispatches next with only rows that have a description and positive quantity", async () => {
    const element = createElement("c-claim-line-items", { is: ClaimLineItems });
    document.body.appendChild(element);

    const descriptionInput = element.shadowRoot.querySelector(
      'lightning-input[data-field="description"]'
    );
    descriptionInput.dispatchEvent(
      new CustomEvent("change", { detail: { value: "Replacement valve" } })
    );
    await Promise.resolve();

    const handler = jest.fn();
    element.addEventListener("next", handler);

    const continueButton = Array.from(
      element.shadowRoot.querySelectorAll("lightning-button")
    ).find((btn) => btn.label === "Continue");
    continueButton.click();

    expect(handler).toHaveBeenCalledTimes(1);
    const { lineItems } = handler.mock.calls[0][0].detail;
    expect(lineItems).toHaveLength(1);
    expect(lineItems[0].description).toBe("Replacement valve");
  });

  it("excludes rows with no description from submission", () => {
    const element = createElement("c-claim-line-items", { is: ClaimLineItems });
    document.body.appendChild(element);

    const handler = jest.fn();
    element.addEventListener("next", handler);

    const continueButton = Array.from(
      element.shadowRoot.querySelectorAll("lightning-button")
    ).find((btn) => btn.label === "Continue");
    continueButton.click();

    expect(handler.mock.calls[0][0].detail.lineItems).toHaveLength(0);
  });
});
