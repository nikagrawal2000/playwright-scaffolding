import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-eslint-disable-scaffold', () => {
    test('no-eslint-disable-scaffold', { tag: '@smoke' }, async ({ page }) => {
        // eslint-disable-next-line scaffold/no-xpath
        await expect(page.getByRole('main')).toBeVisible();
    });
});
