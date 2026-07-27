import { createElement } from "lwc";
import EscalationBanner from "c/escalationBanner";
import { subscribe, unsubscribe } from "lightning/empApi";

const MOCK_MESSAGE = {
  data: {
    event: { replayId: 1 },
    payload: {
      Claim_Number__c: "CLM-0001",
      Region__c: "Northeast"
    }
  }
};

describe("c-escalation-banner", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("shows a listening message with no escalations yet", () => {
    const element = createElement("c-escalation-banner", {
      is: EscalationBanner
    });
    document.body.appendChild(element);

    expect(element.shadowRoot.textContent).toContain(
      "Listening for claim escalations"
    );
  });

  it("subscribes to the Claim Escalated platform event channel on connect", () => {
    const element = createElement("c-escalation-banner", {
      is: EscalationBanner
    });
    document.body.appendChild(element);

    expect(subscribe).toHaveBeenCalledWith(
      "/event/Claim_Escalated__e",
      -1,
      expect.any(Function)
    );
  });

  it("renders and toasts when an escalation event arrives", async () => {
    subscribe.mockImplementation((channel, replayId, callback) => {
      callback(MOCK_MESSAGE);
      return Promise.resolve({});
    });
    const toastHandler = jest.fn();

    const element = createElement("c-escalation-banner", {
      is: EscalationBanner
    });
    element.addEventListener("lightning__showtoast", toastHandler);
    document.body.appendChild(element);
    await Promise.resolve();

    expect(element.shadowRoot.textContent).toContain("CLM-0001");
    expect(element.shadowRoot.textContent).toContain("Northeast");
    expect(toastHandler).toHaveBeenCalledTimes(1);
    expect(toastHandler.mock.calls[0][0].detail.message).toContain("CLM-0001");
  });

  it("unsubscribes on disconnect", async () => {
    const element = createElement("c-escalation-banner", {
      is: EscalationBanner
    });
    document.body.appendChild(element);
    await Promise.resolve();
    document.body.removeChild(element);

    expect(unsubscribe).toHaveBeenCalled();
  });
});
