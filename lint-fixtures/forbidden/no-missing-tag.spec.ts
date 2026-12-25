import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-missing-tag', () => {
    test('no-missing-tag', async ({ page }) => {
        await expect(page).toHaveURL(/./);
    });
});
