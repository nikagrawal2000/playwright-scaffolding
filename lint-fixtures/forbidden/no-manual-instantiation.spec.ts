import { expect, test } from '../../../fixtures/pom/test-options';

class ForbiddenPage {
    constructor(private readonly page: unknown) {}

    describe(): string {
        return String(this.page);
    }
}

test.describe('forbidden: no-manual-instantiation', () => {
    test('no-manual-instantiation', { tag: '@smoke' }, async ({ page }) => {
        const forbidden = new ForbiddenPage(page);
        forbidden.describe();
        await expect(page).toHaveURL(/./);
    });
});
